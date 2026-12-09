open Wire

type phase = Created | Running | Shutdown | Exited of int

type t = {
  workspace : Workspace.t;
  mutable phase : phase;
  mutable proof_actions : bool;
}

type step = { messages : Json.t list; exit_code : int option }

let create ?workspace () =
  let workspace =
    match workspace with Some value -> value | None -> Workspace.create ()
  in
  { workspace; phase = Created; proof_actions = false }

let supports_proof_actions capabilities =
  let workspace = object_path capabilities [ "workspace"; "workspaceEdit" ] in
  let versioned =
    match Json.member workspace "documentChanges" with
    | None | Some (Json.Bool false) -> false
    | Some (Json.Bool true) -> true
    | _ -> invalid "expected documentChanges boolean"
  in
  let actions = object_path capabilities [ "textDocument"; "codeAction" ] in
  let literals =
    match Json.member actions "codeActionLiteralSupport" with
    | None -> false
    | Some value ->
        ignore (require_object value);
        true
  in
  versioned && literals

let initialize session request =
  let value = params request in
  let capabilities = require_object (required value "capabilities") in
  session.proof_actions <- supports_proof_actions capabilities;
  session.phase <- Running;
  object_
    [
      ( "capabilities",
        object_
          ([
             ("positionEncoding", Json.string "utf-16");
             ( "textDocumentSync",
               object_ [ ("openClose", Json.bool true); ("change", Json.int 1) ]
             );
             ("documentFormattingProvider", Json.bool true);
             ("documentSymbolProvider", Json.bool true);
           ]
          @
          if session.proof_actions then
            [ ("codeActionProvider", Json.bool true) ]
          else []) );
      ( "serverInfo",
        object_
          [
            ("name", Json.string "agx"); ("version", Json.string "development");
          ] );
    ]

let open_document session value = snd (document session.workspace value)

let is_notification = function
  | "initialized" | "exit" | "textDocument/didOpen" | "textDocument/didChange"
  | "textDocument/didClose" | "$/cancelRequest" | "$/setTrace" ->
      true
  | _ -> false

let dispatch session (request : Json_rpc.request) =
  let notification = request.id = None in
  let reply value =
    match request.id with
    | None -> []
    | Some id -> [ Json_rpc.response ~id value ]
  in
  let reject code message =
    match request.id with
    | None -> [ log message ]
    | Some id -> [ Json_rpc.error ~id ~code message ]
  in
  try
    (match request.id with
    | None | Some (Json.String _) -> ()
    | Some (Json.Number _ as value) -> (
        match Json.integer value with
        | Some value when value >= -2147483648 && value <= 2147483647 -> ()
        | _ -> raise (Request_error (-32600, "invalid LSP request ID")))
    | _ -> raise (Request_error (-32600, "invalid LSP request ID")));
    if request.method_ = "exit" && notification then (
      let code = if session.phase = Shutdown then 0 else 1 in
      session.phase <- Exited code;
      [])
    else
      match session.phase with
      | Exited _ -> []
      | Created ->
          if request.method_ = "initialize" && not notification then
            reply (initialize session request)
          else if notification then []
          else reject (-32002) "server is not initialized"
      | Shutdown ->
          if notification then [] else reject (-32600) "server is shut down"
      | Running -> (
          if is_notification request.method_ && not notification then
            raise (Request_error (-32600, "method requires a notification"));
          match request.method_ with
          | "initialized" | "$/cancelRequest" | "$/setTrace" -> []
          | "textDocument/didOpen" ->
              [ Sync.did_open session.workspace (params request) ]
          | "textDocument/didChange" ->
              [ Sync.did_change session.workspace (params request) ]
          | "textDocument/didClose" ->
              [ Sync.did_close session.workspace (params request) ]
          | "shutdown" when not notification ->
              session.phase <- Shutdown;
              reply Json.null
          | "textDocument/formatting" when not notification ->
              let value = params request in
              reply (Edits.formatting (open_document session value) value)
          | "textDocument/documentSymbol" when not notification ->
              reply (Outline.symbols (open_document session (params request)))
          | "textDocument/codeAction"
            when (not notification) && session.proof_actions ->
              let value = params request in
              reply (Edits.proof_actions (open_document session value) value)
          | "initialize" -> reject (-32600) "server is already initialized"
          | _ ->
              if notification then []
              else reject (-32601) "method is not implemented")
  with
  | Request_error (code, message) -> reject code message
  | Json.Duplicate_member name ->
      reject (-32602) ("duplicate field: " ^ bounded_text name)
  | Workspace.Stale_version -> reject (-32602) "stale document version ignored"
  | Workspace.Already_open -> reject (-32602) "document is already open"
  | Workspace.Closed_document -> reject (-32602) "document is closed"
  | Workspace.Resource_exhausted _ | Index.Resource_exhausted
  | Json.Resource_exhausted ->
      reject (-32001)
        "request resource budget exhausted; reopen any rejected document update"
  | Invalid_argument message -> reject (-32602) (bounded_text message)

let step session messages =
  {
    messages;
    exit_code =
      (match session.phase with Exited code -> Some code | _ -> None);
  }

let handle session value =
  let messages =
    try dispatch session (Json_rpc.request value)
    with Json_rpc.Invalid_request ->
      [ Json_rpc.error ~id:Json.null ~code:(-32600) "invalid request" ]
  in
  step session messages

let receive session body =
  try handle session (Json.parse body) with
  | Json.Error _ ->
      step session
        [ Json_rpc.error ~id:Json.null ~code:(-32700) "invalid JSON" ]
  | Json.Resource_exhausted ->
      step session
        [
          Json_rpc.error ~id:Json.null ~code:(-32001)
            "message resource budget exhausted";
        ]

let encode message =
  try Json.render message
  with Json.Resource_exhausted ->
    let fallback =
      match Json.member message "id" with
      | Some id ->
          Json_rpc.error ~id ~code:(-32001) "response resource budget exhausted"
      | None -> log "notification resource budget exhausted"
    in
    Json.render fallback

let serve input output =
  let session = create () in
  let rec loop () =
    match Json_rpc.read input with
    | None -> 1
    | Some body -> (
        let result = receive session body in
        List.iter
          (fun message -> Json_rpc.write output (encode message))
          result.messages;
        match result.exit_code with Some code -> code | None -> loop ())
  in
  loop ()
