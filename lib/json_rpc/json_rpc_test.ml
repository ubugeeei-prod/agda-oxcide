open Test_support

let () =
  describe "json_rpc"
    (let with_input text action =
       let path = Filename.temp_file "agx_rpc_" ".bin" in
       Fun.protect
         ~finally:(fun () -> Sys.remove path)
         (fun () ->
           Out_channel.with_open_bin path (fun channel ->
               output_string channel text);
           In_channel.with_open_bin path action)
     in

     let read ?max_bytes text =
       with_input text (fun channel -> Json_rpc.read ?max_bytes channel)
     in

     let fails_with message ?max_bytes text =
       raises ~expected:message
         ~matches:(function
           | Json_rpc.Framing_error actual -> String.equal actual message
           | _ -> false)
         (fun () -> ignore (read ?max_bytes text))
     in

     let negative message exercise =
       raises ~expected:message
         ~matches:(function
           | Invalid_argument actual -> String.equal actual message | _ -> false)
         exercise
     in

     let framed headers body = String.concat "" headers ^ "\r\n" ^ body in
     [
       it
         "should ensure that frames preserve Unicode byte lengths and \
          boundaries" (fun () ->
           with_input "Content-Length: 6\r\n\r\nλ😀Content-Length: 0\r\n\r\n"
             (fun channel ->
               equal_string ~expected:"λ😀" (Option.get (Json_rpc.read channel));
               equal_string ~expected:"" (Option.get (Json_rpc.read channel));
               require
                 (Json_rpc.read channel = None)
                 "clean EOF was not a boundary");
           with_input
             "content-length: 4\r\n\
              Content-Type: application/vscode-jsonrpc; charset=utf8\r\n\
              \r\n\
              null" (fun channel ->
               equal_string ~expected:"null"
                 (Option.get (Json_rpc.read channel))));
       it "should ensure that malformed, truncated, and ambiguous frames fail"
         (fun () ->
           let rejects text =
             raises ~expected:"invalid message framing"
               ~matches:(function
                 | Json_rpc.Framing_error _ -> true | _ -> false)
               (fun () ->
                 with_input text (fun channel -> ignore (Json_rpc.read channel)))
           in
           List.iter rejects
             [
               "Content-Length: 1\n\n0";
               "\r\n";
               "Content-Length: -1\r\n\r\n";
               "Content-Length: +1\r\n\r\n";
               "Content-Length: 1.0\r\n\r\n";
               "Content-Length: 1\r\ncontent-length: 1\r\n\r\n0";
               "Content-Length: 99999999999999999999999999999\r\n\r\n";
               "Content-Length: 1\r\n\
                Content-Type: application/vscode-jsonrpc; charset=utf-16\r\n\
                \r\n\
                0";
               "Content-Length: 2\r\n\r\n0";
               "Content-Length:\r4\r\n\r\nnull";
               "X: " ^ String.make 8192 'a';
             ];
           let frame = "Content-Length: 4\r\n\r\nnull" in
           for length = 1 to String.length frame - 1 do
             rejects (String.sub frame 0 length)
           done;
           rejects
             (String.concat "" (List.init 33 (fun _ -> "X: y\r\n")) ^ "\r\n"));
       it "should ensure that input and output quotas count bytes" (fun () ->
           with_input "Content-Length: 4\r\n\r\nnull" (fun channel ->
               raises ~expected:"body cap before allocation"
                 ~matches:(function
                   | Json_rpc.Framing_error _ -> true | _ -> false)
                 (fun () -> ignore (Json_rpc.read ~max_bytes:3 channel)));
           let path = Filename.temp_file "agx_rpc_output_" ".bin" in
           Fun.protect
             ~finally:(fun () -> Sys.remove path)
             (fun () ->
               Out_channel.with_open_bin path (fun channel ->
                   Json_rpc.write channel "λ😀");
               In_channel.with_open_bin path (fun channel ->
                   equal_string ~expected:"Content-Length: 6\r\n\r\nλ😀"
                     (In_channel.input_all channel))));
       (* A charset may be quoted only as a whole. *)
       it "should ensure that quoted charsets are unwrapped whole" (fun () ->
           let content_type value =
             framed
               [
                 "Content-Length: 1\r\n";
                 "Content-Type: text/x; charset=" ^ value ^ "\r\n";
               ]
               "0"
           in
           List.iter
             (fun value ->
               equal_string ~expected:"0"
                 (Option.get (read (content_type value))))
             [ "\"utf-8\""; "utf8"; " \"UTF8\" " ];
           List.iter
             (fun value ->
               fails_with "unsupported message character encoding"
                 (content_type value))
             [ "\""; "\"\""; "\"utf-8"; "utf-8\""; "\"utf-16\"" ];
           fails_with "duplicate Content-Type"
             (framed
                [
                  "Content-Length: 1\r\n";
                  "Content-Type: text/x\r\n";
                  "Content-Type: text/x\r\n";
                ]
                "0"));
       (* Header lines end in CRLF, keep tabs and visible ASCII, and refuse every
   other control or non-ASCII byte. *)
       it "should ensure that header bytes are visible ASCII or tab" (fun () ->
           equal_string ~expected:"0"
             (Option.get
                (read (framed [ "Content-Length: 1\r\n"; "X:\t~\r\n" ] "0")));
           fails_with "bare carriage return in message header"
             (framed [ "\rX: y\r\n"; "Content-Length: 1\r\n" ] "0");
           fails_with "message headers require CRLF" "Content-Length: 1\n\r\n0";
           List.iter
             (fun byte ->
               fails_with "invalid message header byte"
                 (framed [ "Content-Length: 1\r\n"; "X: " ^ byte ^ "\r\n" ] "0"))
             [ "\x7f"; "\x80"; "\x1f" ];
           equal_string ~expected:"0"
             (Option.get
                (read (framed [ "X:y\r\n"; "Content-Length: 1\r\n" ] "0")));
           fails_with "invalid message header field" (framed [ ":y\r\n" ] ""));
       (* Every decimal digit counts, and the budget admits exactly its own size. *)
       it "should ensure that content lengths are decimal within the budget"
         (fun () ->
           equal_string ~expected:"123456789"
             (Option.get (read "Content-Length: 9\r\n\r\n123456789"));
           fails_with "invalid Content-Length" "Content-Length: 1:\r\n\r\n0";
           fails_with "invalid Content-Length" "Content-Length: 1a\r\n\r\n0";
           fails_with "empty Content-Length" "Content-Length: \r\n\r\n";
           let body = String.make 100 'x' in
           equal_string ~expected:body
             (Option.get
                (read ~max_bytes:100 ("Content-Length: 100\r\n\r\n" ^ body)));
           List.iter
             (fun length ->
               fails_with "message body byte budget exhausted" ~max_bytes:100
                 ("Content-Length: " ^ length ^ "\r\n\r\n"))
             [ "101"; "110"; "1000" ];
           equal_string ~expected:""
             (Option.get (read ~max_bytes:0 "Content-Length: 0\r\n\r\n"));
           negative "Json_rpc.read: negative limit" (fun () ->
               ignore (read ~max_bytes:(-1) "")));
       (* A frame may carry 32 header fields and no more. *)
       it "should ensure that a frame carries 32 header fields" (fun () ->
           let fields count = List.init count (fun _ -> "X: y\r\n") in
           equal_string ~expected:"0"
             (Option.get
                (read (framed ("Content-Length: 1\r\n" :: fields 31) "0")));
           fails_with "message header field budget exhausted"
             (framed ("Content-Length: 1\r\n" :: fields 32) "0"));
       (* Both directions admit 16 MiB by default; writing checks its own limit. *)
       it "should ensure that the default budget is 16 MiB" (fun () ->
           let size = 16 * 1024 * 1024 in
           let body = String.make size 'x' in
           equal_int ~expected:size
             (String.length
                (Option.get
                   (read
                      (Printf.sprintf "Content-Length: %d\r\n\r\n%s" size body))));
           fails_with "message body byte budget exhausted"
             (Printf.sprintf "Content-Length: %d\r\n\r\n" (size + 1));
           let path = Filename.temp_file "agx_rpc_limit_" ".bin" in
           Fun.protect
             ~finally:(fun () -> Sys.remove path)
             (fun () ->
               Out_channel.with_open_bin path (fun channel ->
                   let exhausted max_bytes body =
                     raises ~expected:"message body byte budget exhausted"
                       ~matches:(function
                         | Json_rpc.Framing_error message ->
                             String.equal message
                               "message body byte budget exhausted"
                         | _ -> false)
                       (fun () -> Json_rpc.write ?max_bytes channel body)
                   in
                   Json_rpc.write channel body;
                   exhausted None (body ^ "x");
                   Json_rpc.write ~max_bytes:1 channel "a";
                   Json_rpc.write ~max_bytes:0 channel "";
                   exhausted (Some 0) "a";
                   negative "Json_rpc.write: negative limit" (fun () ->
                       Json_rpc.write ~max_bytes:(-1) channel ""));
               equal_int
                 ~expected:
                   (String.length
                      (Printf.sprintf "Content-Length: %d\r\n\r\n" size)
                   + size
                   + String.length "Content-Length: 1\r\n\r\na"
                   + String.length "Content-Length: 0\r\n\r\n")
                 (In_channel.with_open_bin path In_channel.length
                 |> Int64.to_int)));
       it "should ensure that envelopes preserve arbitrary numeric IDs"
         (fun () ->
           let text =
             "{\"jsonrpc\":\"2.0\",\"id\":123456789012345678901234567890,\"method\":\"hello\"}"
           in
           let request = Json_rpc.request (Json.parse text) in
           equal_string ~expected:"hello" request.method_;
           let response =
             Json_rpc.response ~id:(Option.get request.id) Json.null
           in
           equal_string ~expected:"123456789012345678901234567890"
             (Json.render (Option.get (Json.member response "id"))));
       it "should ensure that notifications and invalid requests stay distinct"
         (fun () ->
           let note =
             Json_rpc.request
               (Json_rpc.notification ~method_:"hello" (Json.object_ []))
           in
           require (note.id = None) "notification gained a response ID";
           List.iter
             (fun text ->
               raises ~expected:"invalid JSON-RPC request"
                 ~matches:(function
                   | Json_rpc.Invalid_request -> true | _ -> false)
                 (fun () -> ignore (Json_rpc.request (Json.parse text))))
             [
               "[]";
               "{}";
               "{\"jsonrpc\":\"1.0\",\"method\":\"x\"}";
               "{\"jsonrpc\":\"2.0\",\"method\":\"x\",\"id\":true}";
               "{\"jsonrpc\":\"2.0\",\"method\":\"x\",\"method\":\"y\"}";
               "{\"jsonrpc\":\"2.0\",\"method\":\"x\",\"params\":null}";
             ]);
     ])
