(* Document synchronization: open, full-text change, close, and the
   diagnostics published for each new snapshot. *)

open Wire

let diagnostics document =
  let messages =
    try
      let checked =
        match Workspace.check document with
        | Ok _ -> []
        | Error (error : Check.diagnostic) ->
            [
              diagnostic document ~severity:1 ~start:error.start
                ~length:error.length error.message;
            ]
      in
      let linted =
        match Workspace.lint document with
        | Error _ -> []
        | Ok report ->
            List.map
              (fun (error : Lint.diagnostic) ->
                diagnostic document ~severity:2 ~start:error.start
                  ~length:error.length error.message)
              report.diagnostics
      in
      checked @ linted
    with Index.Resource_exhausted ->
      [
        object_
          [
            ("range", zero_range);
            ("severity", Json.int 1);
            ("source", Json.string "agx");
            ("message", Json.string "position index resource budget exhausted");
          ];
      ]
  in
  publish ~uri:(Workspace.uri document)
    ~version:(Workspace.version document)
    messages

type open_request = { uri : string; version : int; source : Source.t }

let parse_open value =
  let item = require_object (required value "textDocument") in
  let uri = text (required item "uri") in
  let version = integer (required item "version") in
  if text (required item "languageId") <> "agda" then
    invalid "expected Agda document";
  let source = Source.of_string (text (required item "text")) in
  { uri; version; source }

let did_open workspace { uri; version; source } =
  diagnostics (Workspace.open_document workspace ~uri ~version source)

let latest_source value =
  let changes =
    match required value "contentChanges" with
    | Json.Array changes -> changes
    | _ -> invalid "expected contentChanges array"
  in
  let rec latest remaining last = function
    | [] -> Option.map Source.of_string last
    | change :: rest ->
        if remaining = 0 then resource ();
        let change = require_object change in
        if
          Json.object_member change "range" <> None
          || Json.object_member change "rangeLength" <> None
        then invalid "only full-text synchronization is supported";
        latest (remaining - 1) (Some (text (required change "text"))) rest
  in
  latest 4096 None changes

let did_change workspace value =
  let identifier, document = document workspace value in
  (* A rejected new snapshot cannot leave the old one available as if it were
     synchronized. Stale older messages above leave the current snapshot alone. *)
  try
    let version = integer (required identifier "version") in
    if version <= Workspace.version document then raise Workspace.Stale_version;
    let source =
      match latest_source value with
      | None -> Workspace.source document
      | Some source -> source
    in
    Workspace.change workspace document ~version source;
    diagnostics document
  with
  | Workspace.Stale_version -> raise Workspace.Stale_version
  | Request_error (code, message) ->
      Workspace.close workspace document;
      raise (Request_error (code, message ^ "; reopen the document"))
  | error ->
      Workspace.close workspace document;
      raise error

let did_close workspace document =
  let uri = Workspace.uri document in
  Workspace.close workspace document;
  publish ~uri []
