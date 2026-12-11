open Wire

type phase = Created | Running | Shutdown | Exited of int

type t = {
  workspace : Workspace.t;
  sync : Sync.t;
  mutable phase : phase;
  mutable proof_actions : bool;
}

type files = Sync.files = {
  includes : string list @@ global;
  read : string -> limit:int -> (Source.t option, Check.import_error) result
  @@ global;
}

type step = { messages : Json.t list; exit_code : int option }

let create ?workspace () =
  let workspace =
    match workspace with Some value -> value | None -> Workspace.create ()
  in
  {
    workspace;
    sync = Sync.create workspace;
    phase = Created;
    proof_actions = false;
  }

let supports_proof_actions capabilities =
  let workspace = object_path capabilities [ "workspace"; "workspaceEdit" ] in
  let versioned =
    match Json.object_member workspace "documentChanges" with
    | None | Some (Json.Bool false) -> false
    | Some (Json.Bool true) -> true
    | _ -> invalid "expected documentChanges boolean"
  in
  let actions = object_path capabilities [ "textDocument"; "codeAction" ] in
  let literals =
    match Json.object_member actions "codeActionLiteralSupport" with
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
               object_ [ ("openClose", Json.bool true); ("change", Json.int 2) ]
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

type method_kind =
  | Initialize
  | Exit
  | Ignore
  | Open
  | Change
  | Close
  | Shutdown_request
  | Format
  | Symbols
  | Actions
  | Unknown

let method_kind = function
  | "initialize" -> Initialize
  | "exit" -> Exit
  | "initialized" | "$/cancelRequest" | "$/setTrace" -> Ignore
  | "textDocument/didOpen" -> Open
  | "textDocument/didChange" -> Change
  | "textDocument/didClose" -> Close
  | "shutdown" -> Shutdown_request
  | "textDocument/formatting" -> Format
  | "textDocument/documentSymbol" -> Symbols
  | "textDocument/codeAction" -> Actions
  | _ -> Unknown

let is_notification = function
  | Exit | Ignore | Open | Change | Close -> true
  | Initialize | Shutdown_request | Format | Symbols | Actions | Unknown ->
      false

(* The response, or for a notification the log message, that reports a
   handler failure. Unexpected exceptions propagate. *)
let rec report ~reject = function
  | Sync.Rejected_update (error, messages) -> report ~reject error @ messages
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
  | error -> raise error

let valid_request_id = function
  | None | Some (Json.String _) -> true
  | Some (Json.Number _ as value) -> (
      match Json.integer value with
      | Some value -> value >= -2147483648 && value <= 2147483647
      | None -> false)
  | Some _ -> false

(* Serve one message between initialization and shutdown. *)
let serve session (files @ local) (request : Json_rpc.request) method_ ~reply
    ~reject =
  let notification = request.id = None in
  if is_notification method_ && not notification then
    raise (Request_error (-32600, "method requires a notification"));
  match method_ with
  | Ignore -> []
  | Open -> Sync.did_open session.sync files (Sync.parse_open (params request))
  | Change -> Sync.did_change session.sync files (params request)
  | Close ->
      Sync.did_close session.sync files (open_document session (params request))
  | Shutdown_request when not notification ->
      session.phase <- Shutdown;
      reply Json.null
  | Format when not notification ->
      let value = params request in
      let document =
        Edits.formatting_document (open_document session value) value
      in
      reply (Edits.formatting document)
  | Symbols when not notification ->
      reply (Outline.symbols (open_document session (params request)))
  | Actions when (not notification) && session.proof_actions ->
      let value = params request in
      let document = open_document session value in
      reply
        (Edits.proof_actions
           ~prove:(Sync.prove session.sync files)
           document
           (Edits.parse_code_actions value))
  | Initialize -> reject (-32600) "server is already initialized"
  | _ ->
      if notification then [] else reject (-32601) "method is not implemented"

let dispatch session (files @ local) (request : Json_rpc.request) =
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
    if not (valid_request_id request.id) then
      raise (Request_error (-32600, "invalid LSP request ID"));
    let method_ = method_kind request.method_ in
    if method_ = Exit && notification then (
      let code = if session.phase = Shutdown then 0 else 1 in
      session.phase <- Exited code;
      [])
    else
      match session.phase with
      | Exited _ -> []
      | Created ->
          if method_ = Initialize && not notification then
            reply (initialize session request)
          else if notification then []
          else reject (-32002) "server is not initialized"
      | Shutdown ->
          if notification then [] else reject (-32600) "server is shut down"
      | Running -> serve session files request method_ ~reply ~reject
  with error -> report ~reject error

let step session messages =
  {
    messages;
    exit_code =
      (match session.phase with Exited code -> Some code | _ -> None);
  }

let handle_with_files session (files @ local) value =
  match session.phase with
  | Exited _ -> step session []
  | Created | Running | Shutdown ->
      let messages =
        try dispatch session files (Json_rpc.request value)
        with Json_rpc.Invalid_request ->
          [ Json_rpc.error ~id:Json.null ~code:(-32600) "invalid request" ]
      in
      step session messages

let handle session value = handle_with_files session None value

let receive_with_files session (files @ local) body =
  match session.phase with
  | Exited _ -> step session []
  | Created | Running | Shutdown -> (
      try handle_with_files session files (Json.parse body) with
      | Json.Error _ ->
          step session
            [ Json_rpc.error ~id:Json.null ~code:(-32700) "invalid JSON" ]
      | Json.Resource_exhausted ->
          step session
            [
              Json_rpc.error ~id:Json.null ~code:(-32001)
                "message resource budget exhausted";
            ])

let receive session body = receive_with_files session None body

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

let run ?(files @ local) session ~(next @ local) ~(send @ local) =
  let rec send_messages = function
    | [] -> ()
    | [ message ] -> send (encode message)
    | message :: rest ->
        send (encode message);
        send_messages rest
  in
  let rec loop () =
    match next () with
    | None -> 1
    | Some body -> (
        let result = receive_with_files session files body in
        send_messages result.messages;
        match result.exit_code with Some code -> code | None -> loop ())
  in
  match session.phase with
  | Exited code -> code
  | Created | Running | Shutdown -> loop () [@nontail]
