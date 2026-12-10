open Test_support

let () =
  describe "lsp"
    (let object_ = Json.object_ in
     let field value name = Option.get (Json.member value name) in
     let int_field value name = Option.get (Json.integer (field value name)) in
     let messages (step : Lsp.step) = step.messages in
     let only step =
       match messages step with
       | [ value ] -> value
       | _ -> fail "expected one protocol message"
     in
     let result step = field (only step) "result" in
     let error_code step = int_field (field (only step) "error") "code" in
     let call session method_ params =
       Lsp.handle session
         (object_
            [
              ("jsonrpc", Json.string "2.0");
              ("id", Json.int 7);
              ("method", Json.string method_);
              ("params", params);
            ])
     in
     let notify session method_ params =
       Lsp.handle session (Json_rpc.notification ~method_ params)
     in
     let initialize session =
       call session "initialize" (object_ [ ("capabilities", object_ []) ])
     in
     let uri = "file:///identity.agda" in
     let identifier = object_ [ ("uri", Json.string uri) ] in
     let valid = "id : (A : Set) → A → A\nid A x = x\n" in
     let goal = "id : (A : Set) → A → A\nid A x = ?\n" in
     let open_document session ?(version = 1) text =
       notify session "textDocument/didOpen"
         (object_
            [
              ( "textDocument",
                object_
                  [
                    ("uri", Json.string uri);
                    ("languageId", Json.string "agda");
                    ("version", Json.int version);
                    ("text", Json.string text);
                  ] );
            ])
     in
     let change session version changes =
       notify session "textDocument/didChange"
         (object_
            [
              ( "textDocument",
                object_
                  [ ("uri", Json.string uri); ("version", Json.int version) ] );
              ("contentChanges", Json.array changes);
            ])
     in
     let replace session version text =
       change session version [ object_ [ ("text", Json.string text) ] ]
     in
     let document_params = object_ [ ("textDocument", identifier) ] in
     let format_params =
       object_
         [
           ("textDocument", identifier);
           ( "options",
             object_
               [ ("tabSize", Json.int 2); ("insertSpaces", Json.bool true) ] );
         ]
     in
     [
       it
         "should ensure that lifecycle and capabilities describe implemented \
          behavior" (fun () ->
           let session = Lsp.create () in
           equal_int ~expected:(-32002)
             (error_code (call session "shutdown" (object_ [])));
           require
             (messages (open_document session valid) = [])
             "accepted a document before initialization";
           let capabilities =
             field (result (initialize session)) "capabilities"
           in
           equal_string ~expected:"\"utf-16\""
             (Json.render (field capabilities "positionEncoding"));
           equal_int ~expected:1
             (int_field (field capabilities "textDocumentSync") "change");
           require
             (Json.member capabilities "hoverProvider" = None)
             "advertised unimplemented hover";
           equal_int ~expected:(-32600) (error_code (initialize session));
           require
             (result (call session "shutdown" (object_ [])) = Json.null)
             "shutdown was not acknowledged";
           let exit = notify session "exit" (object_ []) in
           require (exit.exit_code = Some 0) "graceful exit status changed";
           let premature = notify (Lsp.create ()) "exit" (object_ []) in
           require (premature.exit_code = Some 1) "premature exit succeeded");
       it
         "should ensure that diagnostics retain UTF-16 origins and signed \
          versions" (fun () ->
           let session = Lsp.create () in
           ignore (initialize session);
           let published =
             only (open_document session ~version:(-1) "😀 : Set\n😀 = Set\n")
           in
           equal_string ~expected:"\"textDocument/publishDiagnostics\""
             (Json.render (field published "method"));
           let parameters = field published "params" in
           equal_int ~expected:(-1) (int_field parameters "version");
           let diagnostics =
             match field parameters "diagnostics" with
             | Json.Array values -> values
             | _ -> fail "missing diagnostics"
           in
           let diagnostic = List.hd diagnostics in
           let first = field (field diagnostic "range") "start" in
           equal_int ~expected:1 (int_field first "line");
           equal_int ~expected:5 (int_field first "character");
           equal_int ~expected:1 (int_field diagnostic "severity"));
       it "should ensure that fmt, symbols, and check share one graph"
         (fun () ->
           let workspace = Workspace.create () in
           let session = Lsp.create ~workspace () in
           ignore (initialize session);
           ignore (open_document session (valid ^ "  "));
           let document = Option.get (Workspace.find workspace ~uri) in
           let checked = Result.get_ok (Workspace.check document) in
           (match
              result (call session "textDocument/formatting" format_params)
            with
           | Json.Array edits -> require (edits <> []) "lost formatting edits"
           | _ -> fail "expected formatting edits");
           (match
              result
                (call session "textDocument/documentSymbol" document_params)
            with
           | Json.Array [ symbol ] ->
               equal_string ~expected:"\"id\""
                 (Json.render (field symbol "name"))
           | _ -> fail "expected one document symbol");
           ignore (replace session 2 (valid ^ "  "));
           same checked (Result.get_ok (Workspace.check document));
           let counters = Workspace.statistics document in
           equal_int ~expected:1 counters.scans;
           equal_int ~expected:1 counters.parses;
           equal_int ~expected:1 counters.checks);
       it
         "should ensure that goals invalidate success and stale messages \
          cannot rewind" (fun () ->
           let workspace = Workspace.create () in
           let session = Lsp.create ~workspace () in
           ignore (initialize session);
           ignore (open_document session valid);
           let published = only (replace session 2 goal) in
           equal_int ~expected:2
             (int_field (field published "params") "version");
           let document = Option.get (Workspace.find workspace ~uri) in
           require
             (Result.is_error (Workspace.check document))
             "returned stale semantic success";
           let ignored = only (replace session 1 valid) in
           require
             (Json.member ignored "id" = None)
             "notification received an RPC reply";
           equal_int ~expected:2 (Workspace.version document);
           equal_string ~expected:goal
             (Source.bytes (Workspace.source document)));
       it "should ensure that rejected changes remove unsynchronized documents"
         (fun () ->
           let workspace = Workspace.create () in
           let session = Lsp.create ~workspace () in
           ignore (initialize session);
           ignore (open_document session valid);
           ignore
             (change session 2
                [ object_ [ ("text", Json.string ""); ("range", object_ []) ] ]);
           require
             (Workspace.find workspace ~uri = None)
             "served an unsynchronized old snapshot";
           equal_int ~expected:(-32602)
             (error_code (call session "textDocument/formatting" format_params));
           ignore (open_document session valid);
           let close =
             only (notify session "textDocument/didClose" document_params)
           in
           require
             (field (field close "params") "diagnostics" = Json.array [])
             "close retained diagnostics";
           let bounded = Workspace.create ~max_source_bytes:4 () in
           let session = Lsp.create ~workspace:bounded () in
           ignore (initialize session);
           ignore (open_document session "");
           ignore (replace session 2 valid);
           require
             (Workspace.find bounded ~uri = None)
             "oversized change retained old analysis");
       it
         "should ensure that protocol errors recover without notification \
          replies" (fun () ->
           let session = Lsp.create () in
           equal_int ~expected:(-32700) (error_code (Lsp.receive session "{"));
           ignore (initialize session);
           equal_int ~expected:(-32601)
             (error_code (call session "unknown" (object_ [])));
           require
             (messages (notify session "unknown" (object_ [])) = [])
             "replied to unknown notification";
           equal_int ~expected:(-32600)
             (error_code
                (Lsp.receive session
                   "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"x\",\"method\":\"y\"}"));
           equal_int ~expected:(-32600)
             (error_code (call session "textDocument/didOpen" (object_ []))));
       it "should ensure that framed sessions emit only framed JSON" (fun () ->
           let input_path = Filename.temp_file "agx_lsp_input_" ".bin" in
           let output_path = Filename.temp_file "agx_lsp_output_" ".bin" in
           Fun.protect
             ~finally:(fun () ->
               Sys.remove input_path;
               Sys.remove output_path)
             (fun () ->
               Out_channel.with_open_bin input_path (fun channel ->
                   List.iter (Json_rpc.write channel)
                     [
                       "{";
                       "{\"jsonrpc\":\"2.0\",\"id\":1,\"method\":\"initialize\",\"params\":{\"capabilities\":{}}}";
                       "{\"jsonrpc\":\"2.0\",\"id\":2,\"method\":\"shutdown\"}";
                       "{\"jsonrpc\":\"2.0\",\"method\":\"exit\"}";
                     ]);
               In_channel.with_open_bin input_path (fun input ->
                   Out_channel.with_open_bin output_path (fun output ->
                       equal_int ~expected:0 (Lsp.serve input output)));
               In_channel.with_open_bin output_path (fun input ->
                   let replies = ref 0 in
                   while Option.is_some (Json_rpc.read input) do
                     incr replies
                   done;
                   equal_int ~expected:3 !replies)));
     ]
     @
     let proof_capabilities =
       object_
         [
           ( "workspace",
             object_
               [
                 ( "workspaceEdit",
                   object_ [ ("documentChanges", Json.bool true) ] );
               ] );
           ( "textDocument",
             object_
               [
                 ( "codeAction",
                   object_
                     [
                       ( "codeActionLiteralSupport",
                         object_
                           [
                             ( "codeActionKind",
                               object_
                                 [
                                   ( "valueSet",
                                     Json.array [ Json.string "quickfix" ] );
                                 ] );
                           ] );
                     ] );
               ] );
         ]
     in
     let initialize_proofs session =
       call session "initialize"
         (object_ [ ("capabilities", proof_capabilities) ])
     in
     let action_params ?(only = [ "quickfix" ]) first last =
       let point column =
         object_ [ ("line", Json.int 1); ("character", Json.int column) ]
       in
       object_
         [
           ("textDocument", identifier);
           ("range", object_ [ ("start", point first); ("end", point last) ]);
           ( "context",
             object_
               [
                 ("diagnostics", Json.array []);
                 ("only", Json.array (List.map Json.string only));
               ] );
         ]
     in
     [
       it
         "should ensure that proof actions reuse queries and check again as \
          source" (fun () ->
           let edits_from_action value =
             match value with
             | Json.Array [ action ] -> (
                 match field (field action "edit") "documentChanges" with
                 | Json.Array [ document ] -> document
                 | _ -> fail "missing versioned document edit")
             | _ -> fail "expected one checked proof action"
           in
           let workspace = Workspace.create () in
           let session = Lsp.create ~workspace () in
           let capabilities =
             field (result (initialize_proofs session)) "capabilities"
           in
           require
             (field capabilities "codeActionProvider" = Json.bool true)
             "proof actions were not negotiated";
           ignore (open_document session goal);
           let action =
             result (call session "textDocument/codeAction" (action_params 9 9))
           in
           let edit = edits_from_action action in
           equal_int ~expected:1
             (int_field (field edit "textDocument") "version");
           let document = Option.get (Workspace.find workspace ~uri) in
           let index = Workspace.positions document in
           let replacement =
             match field edit "edits" with
             | Json.Array [ edit ] ->
                 let range = field edit "range" in
                 let offset name =
                   let point = field range name in
                   Index.byte_offset index ~line:(int_field point "line")
                     ~character:(int_field point "character")
                 in
                 let start = offset "start" in
                 let finish = offset "end" in
                 let inserted =
                   match field edit "newText" with
                   | Json.String value -> value
                   | _ -> fail "missing proof text"
                 in
                 Result.get_ok
                   (Source.replace
                      (Workspace.source document)
                      ~start ~removed:(finish - start) ~inserted)
             | _ -> fail "expected one goal edit"
           in
           require
             (Result.is_ok (Check.run replacement))
             "returned proof edit does not check as source";
           ignore (replace session 2 goal);
           let refreshed =
             edits_from_action
               (result
                  (call session "textDocument/codeAction" (action_params 9 9)))
           in
           equal_int ~expected:2
             (int_field (field refreshed "textDocument") "version");
           equal_int ~expected:1 (Workspace.statistics document).proofs;
           equal_int ~expected:1 (Workspace.statistics document).parses;
           ignore (replace session 3 (Source.bytes replacement));
           require
             (Result.is_ok (Workspace.check document))
             "accepted edit did not clear the goal");
       it
         "should ensure that proof actions respect capabilities, ranges, and \
          failure" (fun () ->
           let plain = Lsp.create () in
           ignore (initialize plain);
           equal_int ~expected:(-32601)
             (error_code
                (call plain "textDocument/codeAction" (action_params 9 9)));
           let session = Lsp.create () in
           ignore (initialize_proofs session);
           ignore (open_document session goal);
           List.iter
             (fun parameters ->
               require
                 (result (call session "textDocument/codeAction" parameters)
                 = Json.array [])
                 "offered a proof outside the requested range or kind")
             [
               action_params 0 8;
               action_params 0 9;
               action_params ~only:[ "source" ] 9 9;
             ];
           equal_int ~expected:(-32602)
             (error_code
                (call session "textDocument/codeAction" (action_params 10 9)));
           ignore (replace session 2 "bad : (A : Set) → A\nbad = ?\n");
           require
             (result
                (call session "textDocument/codeAction" (action_params 6 7))
             = Json.array [])
             "invented an inhabitant for an arbitrary type");
       it
         "should ensure that full-text batches publish only the last valid \
          snapshot" (fun () ->
           let workspace = Workspace.create () in
           let session = Lsp.create ~workspace () in
           ignore (initialize session);
           ignore (open_document session valid);
           let document = Option.get (Workspace.find workspace ~uri) in
           let checked = Result.get_ok (Workspace.check document) in
           ignore
             (change session 2
                [
                  object_ [ ("text", Json.string goal) ];
                  object_ [ ("text", Json.string valid) ];
                ]);
           same checked (Result.get_ok (Workspace.check document));
           equal_int ~expected:1 (Workspace.statistics document).scans;
           ignore (change session 3 []);
           equal_int ~expected:3 (Workspace.version document);
           same checked (Result.get_ok (Workspace.check document));
           ignore
             (change session 4
                [
                  object_ [ ("text", Json.string goal) ];
                  object_ [ ("text", Json.string valid); ("range", object_ []) ];
                ]);
           require
             (Workspace.find workspace ~uri = None)
             "partially published a rejected change batch");
       it
         "should ensure that resource failures differ from absent proof actions"
         (fun () ->
           let workspace = Workspace.create ~max_steps:0 () in
           let session = Lsp.create ~workspace () in
           ignore (initialize_proofs session);
           ignore (open_document session goal);
           equal_int ~expected:(-32001)
             (error_code
                (call session "textDocument/codeAction" (action_params 9 9)));
           let session = Lsp.create () in
           ignore (initialize session);
           ignore
             (open_document session
                (String.concat "" (List.init 4097 (fun _ -> " \n"))));
           equal_int ~expected:(-32001)
             (error_code (call session "textDocument/formatting" format_params)));
       it
         "should ensure that datatype and constructor symbols share source \
          outlines" (fun () ->
           let session = Lsp.create () in
           ignore (initialize session);
           ignore
             (open_document session
                "data Nat : Set where\n  zero : Nat\n  suc : Nat → Nat\n");
           match
             result (call session "textDocument/documentSymbol" document_params)
           with
           | Json.Array symbols ->
               let actual =
                 List.map
                   (fun symbol ->
                     (Json.render (field symbol "name"), int_field symbol "kind"))
                   symbols
               in
               require
                 (actual = [ ("\"Nat\"", 10); ("\"zero\"", 9); ("\"suc\"", 9) ])
                 "datatype and constructor outlines lost source order or \
                  symbol kinds"
           | _ -> fail "expected datatype outline symbols");
     ])
