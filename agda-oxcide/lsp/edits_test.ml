open Test_support

let () =
  describe "edits"
    (let object_ = Json.object_ in
     let field value name = Option.get (Json.member value name) in
     let int_field value name = Option.get (Json.integer (field value name)) in
     let uri = "file:///a.agda" in
     let open_ text =
       let workspace = Workspace.create () in
       Workspace.open_document workspace ~uri ~version:7 (Source.of_string text)
     in
     let position line character =
       object_ [ ("line", Json.int line); ("character", Json.int character) ]
     in
     let range first last = object_ [ ("start", first); ("end", last) ] in
     let rejected code run =
       raises
         ~expected:(Printf.sprintf "request error %d" code)
         ~matches:(function
           | Wire.Request_error (found, _) -> found = code | _ -> false)
         (fun () -> ignore (run ()))
     in
     let options ?(tab = Json.int 2) ?(spaces = Json.bool true) () =
       object_
         [ ("options", object_ [ ("tabSize", tab); ("insertSpaces", spaces) ]) ]
     in
     (* The goal is the token "?" at line 1, characters 9 to 10. *)
     let goal = "id : (A : Set) → A → A\nid A x = ?\n" in
     let touching document first last =
       let selection = Edits.selected_range (range first last) in
       let tokens =
         match Workspace.tokens document with
         | Ok tokens -> tokens
         | Error _ -> fail "the source did not scan"
       in
       let found = ref false in
       for index = 0 to Lex.count tokens - 1 do
         if Lex.matches tokens index "?" then
           found := Edits.touches document selection (Lex.token tokens index)
       done;
       !found
     in
     [
       it "should ensure that formatting returns edits for trailing space"
         (fun () ->
           let document = open_ "x : Set₁  \nx = Set\n" in
           (match Edits.formatting document (options ()) with
           | Json.Array [ edit ] ->
               require (field edit "newText" = Json.string "") "the replacement";
               let range = field edit "range" in
               equal_int ~expected:0 (int_field (field range "start") "line");
               equal_int ~expected:8
                 (int_field (field range "start") "character");
               equal_int ~expected:10
                 (int_field (field range "end") "character")
           | _ -> fail "expected one edit");
           match
             Edits.formatting (open_ "x : Set₁\nx = Set\n") (options ())
           with
           | Json.Array [] -> ()
           | _ -> fail "formatted text was edited");
       it "should ensure that formatting options are validated" (fun () ->
           let document = open_ "x : Set₁\n" in
           rejected (-32602) (fun () ->
               Edits.formatting document (options ~tab:(Json.int 0) ()));
           rejected (-32602) (fun () ->
               Edits.formatting document (options ~spaces:(Json.int 1) ()));
           rejected (-32602) (fun () -> Edits.formatting document (object_ [])));
       it "should ensure that a selection is an ordered pair of positions"
         (fun () ->
           let selection =
             Edits.selected_range (range (position 1 2) (position 3 0))
           in
           equal_int ~expected:1 selection.first_line;
           equal_int ~expected:2 selection.first_column;
           equal_int ~expected:3 selection.last_line;
           equal_int ~expected:0 selection.last_column;
           rejected (-32602) (fun () ->
               Edits.selected_range (range (position 3 0) (position 1 2)));
           rejected (-32602) (fun () ->
               Edits.selected_range (range (position 1 5) (position 1 4)));
           rejected (-32602) (fun () ->
               Edits.selected_range (range (position (-1) 0) (position 1 4)));
           rejected (-32602) (fun () -> Edits.selected_range (object_ [])));
       it "should ensure that a cursor touches a token at either end" (fun () ->
           let document = open_ goal in
           require
             (touching document (position 1 9) (position 1 9))
             "before the token";
           require
             (touching document (position 1 10) (position 1 10))
             "after the token";
           require
             (not (touching document (position 1 8) (position 1 8)))
             "one left";
           require
             (not (touching document (position 1 11) (position 1 11)))
             "one right";
           require
             (not (touching document (position 0 9) (position 0 9)))
             "another line");
       it "should ensure that a selection touches a token it overlaps"
         (fun () ->
           let document = open_ goal in
           require
             (touching document (position 1 9) (position 1 10))
             "the token itself";
           require
             (touching document (position 0 0) (position 2 0))
             "the whole text";
           require
             (touching document (position 1 0) (position 1 10))
             "ending inside";
           (* A selection that only meets the token at a boundary does not overlap it. *)
           require
             (not (touching document (position 1 0) (position 1 9)))
             "ending before";
           require
             (not (touching document (position 1 10) (position 2 0)))
             "starting after");
       it "should ensure that only quickfixes are offered" (fun () ->
           let context only =
             object_
               (("diagnostics", Json.array [])
               ::
               (match only with
               | None -> []
               | Some kinds ->
                   [ ("only", Json.array (List.map Json.string kinds)) ]))
           in
           require (Edits.wants_quickfix (context None)) "no filter";
           require
             (Edits.wants_quickfix (context (Some [ "quickfix" ])))
             "quickfix";
           require
             (Edits.wants_quickfix (context (Some [ "refactor"; "quickfix" ])))
             "mixed";
           require
             (not (Edits.wants_quickfix (context (Some [ "refactor" ]))))
             "refactor";
           require
             (not (Edits.wants_quickfix (context (Some []))))
             "an empty filter";
           rejected (-32602) (fun () -> Edits.wants_quickfix (object_ [])));
       it
         "should ensure that a goal under the selection is filled by a \
          versioned edit" (fun () ->
           let action_params first last =
             object_
               [
                 ("range", range first last);
                 ("context", object_ [ ("diagnostics", Json.array []) ]);
               ]
           in
           let document = open_ goal in
           (match
              Edits.proof_actions document
                (action_params (position 1 9) (position 1 9))
            with
           | Json.Array [ action ] -> (
               require (field action "kind" = Json.string "quickfix") "the kind";
               match field (field action "edit") "documentChanges" with
               | Json.Array [ change ] -> (
                   equal_int ~expected:7
                     (int_field (field change "textDocument") "version");
                   match field change "edits" with
                   | Json.Array [ edit ] ->
                       require
                         (field edit "newText" = Json.string "x")
                         "the solution"
                   | _ -> fail "expected one edit")
               | _ -> fail "expected one document change")
           | _ -> fail "expected one action");
           (* Elsewhere in the document nothing is offered. *)
           match
             Edits.proof_actions document
               (action_params (position 0 0) (position 0 0))
           with
           | Json.Array [] -> ()
           | _ -> fail "an action was offered away from the goal");
     ])
