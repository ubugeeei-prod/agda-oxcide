exception Framing_error of string
exception Invalid_request

let fail message = raise (Framing_error message)
let default_body_limit = 16 * 1024 * 1024

(* A parameter value without one pair of surrounding double quotes. *)
let unquote value =
  let length = String.length value in
  if length >= 2 && value.[0] = '"' && value.[length - 1] = '"' then
    String.sub value 1 (length - 2)
  else value

let validate_content_type value =
  let parts = String.split_on_char ';' (String.lowercase_ascii value) in
  List.iter
    (fun parameter ->
      match String.split_on_char '=' parameter with
      | [ name; value ] when String.trim name = "charset" ->
          let value = unquote (String.trim value) in
          if value <> "utf-8" && value <> "utf8" then
            fail "unsupported message character encoding"
      | _ -> ())
    (match parts with [] -> [] | _ :: parameters -> parameters)

(* The body length a Content-Length value advertises, within [max_bytes]. *)
let content_length ~max_bytes text =
  let text = String.trim text in
  if text = "" then fail "empty Content-Length";
  let length = ref 0 in
  String.iter
    (fun byte ->
      if byte < '0' || byte > '9' then fail "invalid Content-Length";
      let digit = Char.code byte - 48 in
      if
        !length > max_bytes / 10
        || (!length = max_bytes / 10 && digit > max_bytes mod 10)
      then fail "message body byte budget exhausted";
      length := (!length * 10) + digit)
    text;
  !length

(* A header line split at its first colon: the lowercase name and the value. *)
let header_field text =
  let colon =
    match String.index_opt text ':' with
    | Some offset when offset > 0 -> offset
    | _ -> fail "invalid message header field"
  in
  ( String.lowercase_ascii (String.sub text 0 colon),
    String.sub text (colon + 1) (String.length text - colon - 1) )

(* One CRLF-terminated header line without its line end. [header] is reused
   line scratch, and [consumed] counts bytes against the 8 KiB budget shared by
   every line of a frame. EOF before a frame's first byte ends the stream. *)
let header_line next_byte header consumed =
  let length = ref 0 in
  let complete = ref false in
  while not !complete do
    if !consumed = 8192 then fail "message header byte budget exhausted";
    let byte =
      try next_byte ()
      with End_of_file ->
        if !consumed = 0 then raise End_of_file
        else fail "truncated message header"
    in
    incr consumed;
    if !length > 0 && Bytes.get header (!length - 1) = '\r' && byte <> '\n' then
      fail "bare carriage return in message header";
    if byte = '\n' then (
      if !length = 0 || Bytes.get header (!length - 1) <> '\r' then
        fail "message headers require CRLF";
      decr length;
      complete := true)
    else (
      if
        byte <> '\r' && byte <> '\t'
        && (Char.code byte < 32 || Char.code byte > 126)
      then fail "invalid message header byte";
      Bytes.set header !length byte;
      incr length)
  done;
  Bytes.sub_string header 0 !length

let read_length ?(max_bytes = default_body_limit) next_byte =
  if max_bytes < 0 then invalid_arg "Json_rpc.read_length: negative limit";
  let header = Bytes.create 8192 in
  let consumed = ref 0 in
  let line () = header_line next_byte header consumed in
  let rec headers count length content_type text =
    if text = "" then length
    else (
      if count = 32 then fail "message header field budget exhausted";
      let name, value = header_field text in
      let length, content_type =
        match name with
        | "content-length" ->
            if Option.is_some length then fail "duplicate Content-Length";
            (Some (content_length ~max_bytes value), content_type)
        | "content-type" ->
            if content_type then fail "duplicate Content-Type";
            validate_content_type value;
            (length, true)
        | _ -> (length, content_type)
      in
      headers (count + 1) length content_type (line ()))
  in
  match line () with
  | exception End_of_file -> None
  | first -> (
      match headers 0 None false first with
      | Some _ as length -> length
      | None -> fail "missing Content-Length")

let frame_header ?(max_bytes = default_body_limit) length =
  if max_bytes < 0 then invalid_arg "Json_rpc.frame_header: negative limit";
  if length < 0 then invalid_arg "Json_rpc.frame_header: negative length";
  if length > max_bytes then fail "message body byte budget exhausted";
  Printf.sprintf "Content-Length: %d\r\n\r\n" length

type request = { id : Json.t option; method_ : string; params : Json.t option }

let request value =
  try
    (match value with Json.Object _ -> () | _ -> raise Invalid_request);
    (match Json.member value "jsonrpc" with
    | Some (Json.String "2.0") -> ()
    | _ -> raise Invalid_request);
    let id = Json.member value "id" in
    (match id with
    | None | Some (Json.Null | Json.String _ | Json.Number _) -> ()
    | _ -> raise Invalid_request);
    let method_ =
      match Json.member value "method" with
      | Some (Json.String text) -> text
      | _ -> raise Invalid_request
    in
    let params = Json.member value "params" in
    (match params with
    | None | Some (Json.Object _ | Json.Array _) -> ()
    | _ -> raise Invalid_request);
    { id; method_; params }
  with Json.Duplicate_member _ -> raise Invalid_request

let envelope fields = Json.object_ (("jsonrpc", Json.string "2.0") :: fields)
let response ~id result = envelope [ ("id", id); ("result", result) ]

let error ~id ~code message =
  envelope
    [
      ("id", id);
      ( "error",
        Json.object_
          [ ("code", Json.int code); ("message", Json.string message) ] );
    ]

let structured caller = function
  | Json.Object _ | Json.Array _ -> ()
  | _ -> invalid_arg (caller ^ ": expected structured parameters")

let call ~id ~method_ params =
  structured "Json_rpc.call" params;
  envelope [ ("id", id); ("method", Json.string method_); ("params", params) ]

let notification ~method_ params =
  structured "Json_rpc.notification" params;
  envelope [ ("method", Json.string method_); ("params", params) ]
