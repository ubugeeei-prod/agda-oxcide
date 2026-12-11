let describe, require, equal_int = Test.(describe, require, equal_int)
let raises, fail = Test.(raises, fail)

let () =
  describe "sync" @@ fun it ->
  let object_ = Json.object_ in
  let did_open workspace value =
    Sync.did_open (Sync.create workspace) None
      (Sync.parse_open (Wire.require_object value))
    |> List.hd
  in
  let did_change workspace value =
    Sync.did_change (Sync.create workspace) None (Wire.require_object value)
    |> List.hd
  in
  let did_close workspace value =
    let _, document = Wire.document workspace (Wire.require_object value) in
    Sync.did_close (Sync.create workspace) None document |> List.hd
  in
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
          object_ [ ("uri", Json.string uri); ("version", Json.int version) ] );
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
      ~matches:(function Wire.Request_error (-32602, _) -> true | _ -> false)
      (fun () -> ignore (run ()))
  in
  it "should publish diagnostics for the opened version" (fun () ->
      let workspace = Workspace.create () in
      let message = did_open workspace (item 3 valid) in
      equal_int ~expected:3 (int_field (published message) "version");
      equal_int ~expected:0 (count message);
      require (field (published message) "uri" = Json.string uri) "the uri");
  it "should report a type error as one error diagnostic" (fun () ->
      let workspace = Workspace.create () in
      let message = did_open workspace (item 1 broken) in
      equal_int ~expected:1 (count message);
      match field (published message) "diagnostics" with
      | Json.Array [ diagnostic ] ->
          equal_int ~expected:1 (int_field diagnostic "severity");
          equal_int ~expected:1
            (int_field (field (field diagnostic "range") "start") "line")
      | _ -> fail "expected one diagnostic");
  it "should open only Agda documents" (fun () ->
      let workspace = Workspace.create () in
      rejected (fun () -> did_open workspace (item ~language:"haskell" 1 valid));
      require (Workspace.find workspace ~uri = None) "the document was opened");
  it "should replace the whole text on a change" (fun () ->
      let workspace = Workspace.create () in
      ignore (did_open workspace (item 1 valid));
      let message = did_change workspace (change 2 [ full broken ]) in
      equal_int ~expected:2 (int_field (published message) "version");
      equal_int ~expected:1 (count message);
      (* Of several changes in one message only the last text counts. *)
      let message =
        did_change workspace (change 3 [ full broken; full valid ])
      in
      equal_int ~expected:0 (count message);
      (* No change at all keeps the text and takes the new version. *)
      let message = did_change workspace (change 4 []) in
      equal_int ~expected:4 (int_field (published message) "version");
      equal_int ~expected:0 (count message));
  it "should leave the snapshot alone for a stale version" (fun () ->
      let workspace = Workspace.create () in
      ignore (did_open workspace (item 5 valid));
      let stale version =
        raises ~expected:"a stale version"
          ~matches:(function Workspace.Stale_version -> true | _ -> false)
          (fun () ->
            ignore (did_change workspace (change version [ Json.null ])))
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
  it "should close the document after an unusable change" (fun () ->
      let workspace = Workspace.create () in
      ignore (did_open workspace (item 1 valid));
      let ranged =
        object_ [ ("range", object_ []); ("text", Json.string "x") ]
      in
      raises ~expected:"a request to reopen"
        ~matches:(function
          | Wire.Request_error (-32602, message) ->
              Source_cases.contains message "reopen the document"
          | _ -> false)
        (fun () -> ignore (did_change workspace (change 2 [ ranged ])));
      (* The client and the server no longer agree on the text. *)
      require (Workspace.find workspace ~uri = None) "the document stayed open");
  it "should clear the diagnostics on close" (fun () ->
      let workspace = Workspace.create () in
      ignore (did_open workspace (item 1 broken));
      let identifier =
        object_ [ ("textDocument", object_ [ ("uri", Json.string uri) ]) ]
      in
      let message = did_close workspace identifier in
      equal_int ~expected:0 (count message);
      require
        (Json.member (published message) "version" = None)
        "a version was sent";
      require (Workspace.find workspace ~uri = None) "the document stayed open";
      rejected (fun () -> did_close workspace identifier));
  let open_file sync files uri text =
    Sync.did_open sync files
      (Sync.parse_open
         (Wire.require_object
            (object_
               [
                 ( "textDocument",
                   object_
                     [
                       ("uri", Json.string uri);
                       ("languageId", Json.string "agda");
                       ("version", Json.int 1);
                       ("text", Json.string text);
                     ] );
               ])))
  in
  let change_file sync files uri version changes =
    Sync.did_change sync files
      (Wire.require_object
         (object_
            [
              ( "textDocument",
                object_
                  [ ("uri", Json.string uri); ("version", Json.int version) ] );
              ("contentChanges", Json.array changes);
            ]))
  in
  let disk = Some { Sync.includes = []; read = (fun _ ~limit:_ -> Ok None) } in
  let base = "file:///p/Base.agda" in
  let main = "file:///p/Main.agda" in
  let base_text = "module Base where\nU : Set₁\nU = Set\n" in
  let main_text = "module Main where\nopen import Base\nV : Set₁\nV = U\n" in
  let transcript steps =
    String.concat ""
      (List.map
         (fun (label, messages) ->
           Printf.sprintf "> %s\n%s" label
             (String.concat ""
                (List.map (fun message -> Json.render message ^ "\n") messages)))
         steps)
  in
  it "should snapshot open imports refreshing their dependents" (fun () ->
      let sync = Sync.create (Workspace.create ()) in
      let opened_base = open_file sync disk base base_text in
      let opened_main = open_file sync disk main main_text in
      let broken =
        change_file sync disk base 2
          [ full "module Base where\nU : Set₁\nU = Set₁\n" ]
      in
      let same = change_file sync disk base 3 [] in
      let renamed =
        change_file sync disk base 4
          [ full "module Base where\nW : Set₁\nW = Set\n" ]
      in
      let _, document =
        Wire.document sync.workspace
          (Wire.require_object
             (object_
                [ ("textDocument", object_ [ ("uri", Json.string base) ]) ]))
      in
      let closed = Sync.did_close sync disk document in
      Snap.check ~file:".snap/imports.snap"
        ~path:"agda-oxcide/lsp/.snap/imports.snap"
        (transcript
           [
             ("open Base", opened_base);
             ("open Main", opened_main);
             ("break Base", broken);
             ("unchanged Base", same);
             ("rename in Base", renamed);
             ("close Base", closed);
           ]));
  it "should refuse a second open of the same file path" (fun () ->
      let sync = Sync.create (Workspace.create ()) in
      ignore (open_file sync disk base base_text);
      raises ~expected:"an already open path"
        ~matches:(function Workspace.Already_open -> true | _ -> false)
        (fun () ->
          ignore (open_file sync disk "file:///p/./Base.agda" base_text)))
