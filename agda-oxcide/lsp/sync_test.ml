open Test_support

let object_ = Json.object_
let field value name = Option.get (Json.member value name)
let int_field value name = Option.get (Json.integer (field value name))
let uri = "file:///a.agda"
let valid = "id : (A : Set) → A → A\nid A x = x\n"
let broken = "id : (A : Set) → A → A\nid A x = A\n"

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

let change version changes =
  object_
    [
      ( "textDocument",
        object_ [ ("uri", Json.string uri); ("version", Json.int version) ] );
      ("contentChanges", Json.array changes);
    ]

let full text = object_ [ ("text", Json.string text) ]
let published message = field message "params"

let count message =
  match field (published message) "diagnostics" with
  | Json.Array list -> List.length list
  | _ -> fail "diagnostics are not an array"

let rejected run =
  raises ~expected:"an invalid request"
    ~matches:(function Wire.Request_error (-32602, _) -> true | _ -> false)
    (fun () -> ignore (run ()))

let opening_publishes_diagnostics_for_that_version () =
  let workspace = Workspace.create () in
  let message = Sync.did_open workspace (item 3 valid) in
  equal_int ~expected:3 (int_field (published message) "version");
  equal_int ~expected:0 (count message);
  require (field (published message) "uri" = Json.string uri) "the uri"

let a_type_error_is_one_error_diagnostic () =
  let workspace = Workspace.create () in
  let message = Sync.did_open workspace (item 1 broken) in
  equal_int ~expected:1 (count message);
  match field (published message) "diagnostics" with
  | Json.Array [ diagnostic ] ->
      equal_int ~expected:1 (int_field diagnostic "severity");
      equal_int ~expected:1
        (int_field (field (field diagnostic "range") "start") "line")
  | _ -> fail "expected one diagnostic"

let only_agda_documents_are_opened () =
  let workspace = Workspace.create () in
  rejected (fun () ->
      Sync.did_open workspace (item ~language:"haskell" 1 valid));
  require (Workspace.find workspace ~uri = None) "the document was opened"

let a_change_replaces_the_whole_text () =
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
  equal_int ~expected:0 (count message)

let a_stale_version_leaves_the_snapshot_alone () =
  let workspace = Workspace.create () in
  ignore (Sync.did_open workspace (item 5 valid));
  let stale version =
    raises ~expected:"a stale version"
      ~matches:(function Workspace.Stale_version -> true | _ -> false)
      (fun () ->
        ignore (Sync.did_change workspace (change version [ full broken ])))
  in
  stale 5;
  stale 4;
  match Workspace.find workspace ~uri with
  | Some document ->
      equal_int ~expected:5 (Workspace.version document);
      require (Result.is_ok (Workspace.check document)) "the text was replaced"
  | None -> fail "a stale change closed the document"

let an_unusable_change_closes_the_document () =
  let workspace = Workspace.create () in
  ignore (Sync.did_open workspace (item 1 valid));
  let ranged = object_ [ ("range", object_ []); ("text", Json.string "x") ] in
  raises ~expected:"a request to reopen"
    ~matches:(function
      | Wire.Request_error (-32602, message) ->
          Source_cases.contains message "reopen the document"
      | _ -> false)
    (fun () -> ignore (Sync.did_change workspace (change 2 [ ranged ])));
  (* The client and the server no longer agree on the text. *)
  require (Workspace.find workspace ~uri = None) "the document stayed open"

let closing_clears_the_diagnostics () =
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
  require (Workspace.find workspace ~uri = None) "the document stayed open";
  rejected (fun () -> Sync.did_close workspace identifier)

let () =
  describe "sync"
    [
      it "should ensure that opening publishes diagnostics for that version"
        opening_publishes_diagnostics_for_that_version;
      it "should ensure that a type error is one error diagnostic"
        a_type_error_is_one_error_diagnostic;
      it "should ensure that only Agda documents are opened"
        only_agda_documents_are_opened;
      it "should ensure that a change replaces the whole text"
        a_change_replaces_the_whole_text;
      it "should ensure that a stale version leaves the snapshot alone"
        a_stale_version_leaves_the_snapshot_alone;
      it "should ensure that an unusable change closes the document"
        an_unusable_change_closes_the_document;
      it "should ensure that closing clears the diagnostics"
        closing_clears_the_diagnostics;
    ]
