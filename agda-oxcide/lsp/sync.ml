(* Document synchronization: open, full-text change, close, and the
   diagnostics published for each new snapshot. *)

open Wire
module Files = Map.Make (String)

type files = Document_imports.files = {
  includes : string list @@ global;
  read : string -> limit:int -> (Source.t option, Check.import_error) result
  @@ global;
}

type checked = {
  dependencies : Document_imports.dependencies;
  error : Check.diagnostic option;
}

type entry = { document : Workspace.document; mutable checked : checked option }
type t = { workspace : Workspace.t; mutable open_files : entry Files.t }

let create workspace = { workspace; open_files = Files.empty }

let overlay sync path =
  Option.map
    (fun entry -> Workspace.source entry.document)
    (Files.find_opt path sync.open_files)

let with_syntax sync (files @ local) path document check =
  match Workspace.syntax document with
  | Error error -> (Error error, Document_imports.empty)
  | Ok syntax ->
      let source_bytes = Source.length (Workspace.source document) in
      Document_imports.with_loader ~files ~overlay:(overlay sync) ~path
        ~source_bytes syntax check

let check_file sync (files @ local) path entry =
  let max_steps = Workspace.max_steps sync.workspace in
  let result, dependencies =
    with_syntax sync files path entry.document (fun ~load syntax ->
        Check.from_syntax ~max_steps ~path ~load syntax)
  in
  let error =
    match result with
    | Ok _ -> None
    | Error (error : Check.diagnostic) -> Some { error with source = None }
  in
  let checked = { dependencies; error } in
  entry.checked <- Some checked;
  error

let prove sync (files @ local) document =
  match (files, Document_imports.file_path (Workspace.uri document)) with
  | Some files, Some path -> (
      match Files.find_opt path sync.open_files with
      | Some { checked = Some checked; _ }
        when not (Document_imports.is_empty checked.dependencies) ->
          let max_steps = Workspace.max_steps sync.workspace in
          fst
            (with_syntax sync files path document (fun ~load syntax ->
                 Prove.from_syntax ~max_steps ~path ~load syntax))
      | _ -> Workspace.prove document)
  | _ -> Workspace.prove document

let diagnostics document checked =
  let messages =
    try
      let checked =
        match checked with
        | None -> []
        | Some (error : Check.diagnostic) -> (
            match error.file with
            | None ->
                [
                  diagnostic document ~severity:1 ~start:error.start
                    ~length:error.length error.message;
                ]
            | Some path ->
                let message =
                  Printf.sprintf "%s:%d:%d: %s" path error.line error.column
                    error.message
                in
                [
                  object_
                    [
                      ("range", zero_range);
                      ("severity", Json.int 1);
                      ("source", Json.string "agx");
                      ("message", Json.string (bounded_text message));
                    ];
                ])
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

let standalone_diagnostics document =
  let checked =
    match Workspace.check document with
    | Ok _ -> None
    | Error error -> Some error
  in
  diagnostics document checked

let refresh_dependents sync (files @ local) changed =
  let rec collect messages bindings =
    match bindings () with
    | Seq.Nil -> List.rev messages
    | Seq.Cons ((path, entry), rest) ->
        let messages =
          match entry.checked with
          | Some checked
            when path <> changed
                 && Document_imports.affected checked.dependencies changed ->
              let error = check_file sync files path entry in
              diagnostics entry.document error :: messages
          | _ -> messages
        in
        collect messages rest
  in
  collect [] (Files.to_seq sync.open_files) [@nontail]

let did_open sync (files @ local) { uri; version; source } =
  match (files, Document_imports.file_path uri) with
  | Some files, Some path ->
      if Files.mem path sync.open_files then raise Workspace.Already_open;
      let document =
        Workspace.open_document sync.workspace ~uri ~version source
      in
      let entry = { document; checked = None } in
      sync.open_files <- Files.add path entry sync.open_files;
      let error = check_file sync files path entry in
      diagnostics document error :: refresh_dependents sync files path
  | _ ->
      let document =
        Workspace.open_document sync.workspace ~uri ~version source
      in
      [ standalone_diagnostics document ]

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

let change_snapshot workspace identifier document value =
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
    let before = Workspace.source document in
    Workspace.change workspace document ~version source;
    before != Workspace.source document
  with
  | Workspace.Stale_version -> raise Workspace.Stale_version
  | Request_error (code, message) ->
      Workspace.close workspace document;
      raise (Request_error (code, message ^ "; reopen the document"))
  | error ->
      Workspace.close workspace document;
      raise error

exception Rejected_update of exn * Json.t list

let close_file sync (files @ local) uri =
  match (files, Document_imports.file_path uri) with
  | Some files, Some path when Files.mem path sync.open_files ->
      sync.open_files <- Files.remove path sync.open_files;
      refresh_dependents sync files path
  | _ -> []

let did_change sync (files @ local) value =
  let identifier, document = document sync.workspace value in
  let uri = Workspace.uri document in
  match change_snapshot sync.workspace identifier document value with
  | changed -> (
      match (files, Document_imports.file_path uri) with
      | Some files, Some path -> (
          match Files.find_opt path sync.open_files with
          | Some entry ->
              let error =
                match entry.checked with
                | Some checked when not changed -> checked.error
                | _ -> check_file sync files path entry
              in
              let current = diagnostics document error in
              if changed then current :: refresh_dependents sync files path
              else [ current ]
          | None -> [ standalone_diagnostics document ])
      | _ -> [ standalone_diagnostics document ])
  | exception error ->
      if Option.is_some (Workspace.find sync.workspace ~uri) then raise error;
      let messages = close_file sync files uri in
      if messages = [] then raise error;
      raise (Rejected_update (error, messages))

let did_close sync (files @ local) document =
  let uri = Workspace.uri document in
  Workspace.close sync.workspace document;
  publish ~uri [] :: close_file sync files uri
