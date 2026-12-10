open Test_support

let () =
  describe "cursor"
    (let cursor ?max_depth ?max_nodes text =
       Cursor.cursor_of ?max_depth ?max_nodes (Lex.scan (Source.of_string text))
     in
     (* An item parser that consumes every token visible to the current item. *)
     let words (cursor : Cursor.cursor) =
       let count = ref 0 in
       while Cursor.kind cursor <> Lex.End do
         ignore (Cursor.take cursor);
         incr count
       done;
       !count
     in
     [
       it "should ensure that trivia is skipped and positions are kept"
         (fun () ->
           let cursor = cursor "a -- comment\n  {- block -} b" in
           require
             (Cursor.kind cursor = Lex.Name)
             "the first token is not a name";
           let first = Cursor.take cursor in
           let second = Cursor.take cursor in
           equal_string ~expected:"a" (Lex.text cursor.tokens first);
           equal_string ~expected:"b" (Lex.text cursor.tokens second);
           require
             (Cursor.kind cursor = Lex.End)
             "tokens remain after the last one";
           require
             (Cursor.begins_line cursor 0 && Cursor.begins_line cursor 1)
             "line starts were not recorded";
           equal_int ~expected:15 (Cursor.column_at cursor 1));
       it "should preserve the line flag and every bit of an index" (fun () ->
           let entries = Cursor.Entries.create 3 in
           List.iter
             (fun starts_line ->
               List.iteri
                 (fun position index ->
                   Cursor.Entries.write entries position index starts_line;
                   equal_int ~expected:index
                     (Cursor.Entries.token entries position);
                   require
                     (Cursor.Entries.begins_line entries position = starts_line)
                     "the token index overwrote the line flag")
                 [ 0; 1; 0x7fff_ffff ])
             [ false; true ]);
       it "should preserve significant token positions and EOF after packing"
         (fun () ->
           let cursor = cursor "a.b -- comment\r\n{-\n comment -}\t c d\n" in
           List.iteri
             (fun position (spelling, starts_line, adjacent) ->
               let token = Cursor.token_at cursor position in
               equal_string ~expected:spelling (Lex.text cursor.tokens token);
               require
                 (Cursor.begins_line cursor position = starts_line)
                 "the significant token has the wrong line flag";
               require
                 (Cursor.adjacent cursor position = adjacent)
                 "concrete token adjacency changed")
             [
               ("a", true, true);
               (".", false, true);
               ("b", false, false);
               ("c", true, false);
               ("d", false, false);
             ];
           equal_int ~expected:5 cursor.count;
           require (Cursor.raw_kind cursor cursor.count = Lex.End) "missing EOF";
           equal_int ~expected:1 (Cursor.column_at cursor cursor.count);
           require
             (not (Cursor.begins_line cursor cursor.count))
             "EOF begins a line");
       it "should ensure that blocks split at their column" (fun () ->
           let cursor = cursor "a b\n  c\nd\n  e f\ng" in
           let items = Cursor.block cursor words in
           require
             (items = [ 3; 3; 1 ])
             "siblings and continuations were grouped wrongly");
       it "should ensure that a shallower line closes the block" (fun () ->
           let cursor = cursor "top\n  x\n  y z\nnext" in
           ignore (Cursor.take cursor);
           cursor.indent <- 1;
           let items = Cursor.block cursor words in
           require
             (items = [ 1; 2 ])
             "the nested block did not stop at its column";
           equal_string ~expected:"next"
             (Lex.text cursor.tokens (Cursor.take cursor)));
       it "should ensure that a block at or left of its parent is empty"
         (fun () ->
           let cursor_of_text text = cursor text in
           let cursor = cursor "top\nnext" in
           ignore (Cursor.take cursor);
           cursor.indent <- 1;
           require
             (Cursor.block cursor words = [])
             "a sibling was taken as a nested block";
           let ended = cursor_of_text "top" in
           ignore (Cursor.take ended);
           require
             (Cursor.block ended words = [])
             "the end of input started a block");
       it "should ensure that semicolons and closers end items" (fun () ->
           let stop_at_semicolon (cursor : Cursor.cursor) =
             let count = ref 0 in
             while
               Cursor.kind cursor <> Lex.End
               && Cursor.kind cursor <> Lex.Semicolon
             do
               ignore (Cursor.take cursor);
               incr count
             done;
             !count
           in
           let separated = cursor "a b ; c ; d e f" in
           require
             (Cursor.block separated stop_at_semicolon = [ 2; 1; 3 ])
             "semicolons";
           let cursor = cursor "( a )" in
           ignore (Cursor.take cursor);
           let stop_at_paren (cursor : Cursor.cursor) =
             let count = ref 0 in
             while Cursor.kind cursor = Lex.Name do
               ignore (Cursor.take cursor);
               incr count
             done;
             !count
           in
           require
             (Cursor.block cursor stop_at_paren = [ 1 ])
             "a closing delimiter";
           require
             (Cursor.kind cursor = Lex.Right_paren)
             "the delimiter was consumed");
       it "should ensure that expectations report the offending token"
         (fun () ->
           let cursor = cursor "a b" in
           Cursor.expect_word cursor "a";
           (match Cursor.expect cursor Lex.Colon with
           | () -> fail "a missing colon was accepted"
           | exception Concrete.Error { token; message } ->
               equal_string ~expected:"b" (Lex.text cursor.tokens token);
               equal_string ~expected:"expected colon" message);
           require
             (not (Cursor.accept cursor Lex.Colon))
             "accept consumed another token";
           require (Cursor.word cursor "b")
             "the cursor moved after a failed expectation");
       it "should ensure that work and nesting are bounded" (fun () ->
           let cursor = cursor ~max_nodes:2 ~max_depth:1 "a" in
           Cursor.spend cursor;
           Cursor.spend cursor;
           raises ~expected:"Concrete.Resource_exhausted"
             ~matches:(function
               | Concrete.Resource_exhausted -> true | _ -> false)
             (fun () -> Cursor.spend cursor);
           Cursor.enter cursor;
           raises ~expected:"Concrete.Resource_exhausted"
             ~matches:(function
               | Concrete.Resource_exhausted -> true | _ -> false)
             (fun () -> Cursor.enter cursor);
           Cursor.leave cursor;
           Cursor.enter cursor;
           invalid_argument (fun () ->
               ignore
                 (Cursor.cursor_of ~max_depth:(-1)
                    (Lex.scan (Source.of_string "")))));
     ])
