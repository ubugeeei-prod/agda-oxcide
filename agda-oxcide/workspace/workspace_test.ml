open Test_support

let () =
  describe "workspace"
    (let valid = "id : (A : Set) → A → A\nid A x = x\n" in
     let goal = "id : (A : Set) → A → A\nid A x = ?\n" in
     let open_ workspace uri text =
       Workspace.open_document workspace ~uri ~version:1 (Source.of_string text)
     in
     [
       it
         "should ensure that queries share tokens and no-op changes reuse \
          results" (fun () ->
           let workspace = Workspace.create () in
           let document = open_ workspace "file:///identity.agda" valid in
           let checked = Result.get_ok (Workspace.check document) in
           let tokens = Result.get_ok (Workspace.tokens document) in
           same tokens (Parse.tokens (Check.syntax checked));
           ignore (Result.get_ok (Workspace.fmt document));
           ignore (Result.get_ok (Workspace.lint document));
           let before = Workspace.statistics document in
           equal_int ~expected:1 before.scans;
           equal_int ~expected:1 before.parses;
           Workspace.change workspace document ~version:2
             (Source.of_string (String.concat "" [ valid; "" ]));
           same checked (Result.get_ok (Workspace.check document));
           equal_int ~expected:2 (Workspace.version document);
           equal_int ~expected:1 (Workspace.statistics document).checks);
       it "should ensure that unrelated documents do not invalidate one another"
         (fun () ->
           let workspace = Workspace.create () in
           let first = open_ workspace "file:///first.agda" valid in
           let second = open_ workspace "file:///second.agda" valid in
           let checked = Result.get_ok (Workspace.check first) in
           Workspace.change workspace second ~version:2 (Source.of_string goal);
           same checked (Result.get_ok (Workspace.check first));
           equal_int ~expected:1 (Workspace.statistics first).scans;
           equal_int ~expected:1 (Workspace.statistics first).checks);
       it "should ensure that invalid changes never return old success"
         (fun () ->
           let workspace = Workspace.create () in
           let document = open_ workspace "file:///identity.agda" valid in
           ignore (Result.get_ok (Workspace.check document));
           Workspace.change workspace document ~version:2
             (Source.of_string goal);
           require
             (Result.is_error (Workspace.check document))
             "returned stale success";
           let proof = Result.get_ok (Workspace.prove document) in
           equal_int ~expected:1 (List.length proof.solutions);
           let syntax = Result.get_ok (Workspace.syntax document) in
           same syntax (Check.syntax proof.checked);
           Workspace.change workspace document ~version:3
             (Source.of_string "\xff");
           require
             (Result.is_error (Workspace.check document))
             "invalid bytes checked";
           require
             (Result.is_error (Workspace.fmt document))
             "invalid bytes formatted";
           Workspace.change workspace document ~version:4
             (Source.of_string valid);
           equal_int ~expected:1
             (Check.declarations (Result.get_ok (Workspace.check document))));
       it "should ensure that rejected versions and sizes preserve snapshots"
         (fun () ->
           let workspace =
             Workspace.create ~max_source_bytes:(String.length valid) ()
           in
           let document = open_ workspace "file:///identity.agda" valid in
           raises ~expected:"stale version"
             ~matches:(function Workspace.Stale_version -> true | _ -> false)
             (fun () ->
               Workspace.change workspace document ~version:1
                 (Source.of_string ""));
           raises ~expected:"source limit"
             ~matches:(function
               | Workspace.Resource_exhausted Workspace.Source_bytes -> true
               | _ -> false)
             (fun () ->
               Workspace.change workspace document ~version:2
                 (Source.of_string (valid ^ " ")));
           equal_int ~expected:1 (Workspace.version document);
           equal_string ~expected:valid
             (Source.bytes (Workspace.source document)));
       it "should ensure that close, reopen, and unknown queries bound identity"
         (fun () ->
           let workspace = Workspace.create ~max_documents:1 ~max_uris:1 () in
           for index = 1 to 100 do
             require
               (Workspace.find workspace
                  ~uri:("file:///missing" ^ string_of_int index)
               = None)
               "unknown lookup created a document"
           done;
           let document = open_ workspace "file:///identity.agda" valid in
           Workspace.close workspace document;
           raises ~expected:"closed handle"
             ~matches:(function
               | Workspace.Closed_document -> true | _ -> false)
             (fun () -> ignore (Workspace.check document));
           let reopened = open_ workspace "file:///identity.agda" goal in
           equal_int ~expected:1 (Workspace.version reopened);
           require
             (Result.is_error (Workspace.check reopened))
             "reopening reused stale success";
           Workspace.close workspace reopened;
           raises ~expected:"lifetime URI cap"
             ~matches:(function
               | Workspace.Resource_exhausted Workspace.Uri_identities -> true
               | _ -> false)
             (fun () -> ignore (open_ workspace "file:///other.agda" valid)));
       it
         "should ensure that ownership, total bytes, and UTF-16 positions are \
          checked" (fun () ->
           let workspace =
             Workspace.create ~max_total_bytes:(String.length valid) ()
           in
           let document = open_ workspace "file:///identity.agda" valid in
           raises ~expected:"aggregate byte cap"
             ~matches:(function
               | Workspace.Resource_exhausted Workspace.Total_bytes -> true
               | _ -> false)
             (fun () -> ignore (open_ workspace "file:///other.agda" "x"));
           invalid_argument (fun () ->
               Workspace.close (Workspace.create ()) document);
           Workspace.change workspace document ~version:2
             (Source.of_string "-- 😀\n");
           let point =
             Index.position (Workspace.positions document) ~offset:7
           in
           equal_int ~expected:5 point.#character;
           equal_int ~expected:0 point.#line);
     ])
