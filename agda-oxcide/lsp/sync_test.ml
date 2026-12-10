open Test_support

let () =
  describe "sync"
    (let object_ = Json.object_ in
     let field value name = Option.get (Json.member value name) in
     let int_field value name = Option.get (Json.integer (field value name)) in
     let uri = "file:///a.agda" in
     let valid = "id : (A : Set) → A → A\nid A x = x\n" in
     let broken = "id : (A : Set) → A → A\nid A x = A\n" in
     let item ?(language = "agda") version text =
       object_
         [
           ( "textDocument",
             object_
               [
                 ("uri", Json.string uri);
                 ("languageId", Json.string language);
                 ("version", Json.int version);
                 ("text", Json.string text);
               ] );
         ]
     in
     let change version changes =
       object_
         [
           ( "textDocument",
             object_ [ ("uri", Json.string uri); ("version", Json.int version) ]
           );
           ("contentChanges", Json.array changes);
         ]
     in
     let full text = object_ [ ("text", Json.string text) ] in
     let published message = field message "params" in
     let count message =
       match field (published message) "diagnostics" with
       | Json.Array list -> List.length list
       | _ -> fail "diagnostics are not an array"
     in
     let rejected run =
       raises ~expected:"an invalid request"
         ~matches:(function
           | Wire.Request_error (-32602, _) -> true | _ -> false)
         (fun () -> ignore (run ()))
     in
     [
       it "should ensure that opening publishes diagnostics for that version"
         (fun () ->
           let workspace = Workspace.create () in
           let message = Sync.did_open workspace (item 3 valid) in
           equal_int ~expected:3 (int_field (published message) "version");
           equal_int ~expected:0 (count message);
           require (field (published message) "uri" = Json.string uri) "the uri");
       it "should ensure that a type error is one error diagnostic" (fun () ->
           let workspace = Workspace.create () in
           let message = Sync.did_open workspace (item 1 broken) in
           equal_int ~expected:1 (count message);
           match field (published message) "diagnostics" with
           | Json.Array [ diagnostic ] ->
               equal_int ~expected:1 (int_field diagnostic "severity");
               equal_int ~expected:1
                 (int_field (field (field diagnostic "range") "start") "line")
           | _ -> fail "expected one diagnostic");
       it "should ensure that only Agda documents are opened" (fun () ->
           let workspace = Workspace.create () in
           rejected (fun () ->
               Sync.did_open workspace (item ~language:"haskell" 1 valid));
           require
             (Workspace.find workspace ~uri = None)
             "the document was opened");
       it "should ensure that a change replaces the whole text" (fun () ->
           let workspace = Workspace.create () in
           ignore (Sync.did_open workspace (item 1 valid));
           let message = Sync.did_change workspace (change 2 [ full broken ]) in
           equal_int ~expected:2 (int_field (published message) "version");
           equal_int ~expected:1 (count message);
           (* Of several changes in one message only the last text counts. *)
           let message =
             Sync.did_change workspace (change 3 [ full broken; full valid ])
           in
           equal_int ~expected:0 (count message);
           (* No change at all keeps the text and takes the new version. *)
           let message = Sync.did_change workspace (change 4 []) in
           equal_int ~expected:4 (int_field (published message) "version");
           equal_int ~expected:0 (count message));
       it "should ensure that a stale version leaves the snapshot alone"
         (fun () ->
           let workspace = Workspace.create () in
           ignore (Sync.did_open workspace (item 5 valid));
           let stale version =
             raises ~expected:"a stale version"
               ~matches:(function
                 | Workspace.Stale_version -> true | _ -> false)
               (fun () ->
                 ignore
                   (Sync.did_change workspace (change version [ full broken ])))
           in
           stale 5;
           stale 4;
           match Workspace.find workspace ~uri with
           | Some document ->
               equal_int ~expected:5 (Workspace.version document);
               require
                 (Result.is_ok (Workspace.check document))
                 "the text was replaced"
           | None -> fail "a stale change closed the document");
       it "should ensure that an unusable change closes the document" (fun () ->
           let workspace = Workspace.create () in
           ignore (Sync.did_open workspace (item 1 valid));
           let ranged =
             object_ [ ("range", object_ []); ("text", Json.string "x") ]
           in
           raises ~expected:"a request to reopen"
             ~matches:(function
               | Wire.Request_error (-32602, message) ->
                   Source_cases.contains message "reopen the document"
               | _ -> false)
             (fun () ->
               ignore (Sync.did_change workspace (change 2 [ ranged ])));
           (* The client and the server no longer agree on the text. *)
           require
             (Workspace.find workspace ~uri = None)
             "the document stayed open");
       it "should ensure that closing clears the diagnostics" (fun () ->
           let workspace = Workspace.create () in
           ignore (Sync.did_open workspace (item 1 broken));
           let identifier =
             object_ [ ("textDocument", object_ [ ("uri", Json.string uri) ]) ]
           in
           let message = Sync.did_close workspace identifier in
           equal_int ~expected:0 (count message);
           require
             (Json.member (published message) "version" = None)
             "a version was sent";
           require
             (Workspace.find workspace ~uri = None)
             "the document stayed open";
           rejected (fun () -> Sync.did_close workspace identifier));
     ])
