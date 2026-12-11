let describe, assert_eq, equal_int = Test.(describe, assert_eq, equal_int)
let equal_string, raises = Test.(equal_string, raises)
let invalid_argument, fail = Test.(invalid_argument, fail)

let () =
  describe "cursor" @@ fun it ->
  let cursor ?max_depth ?max_nodes text =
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
  it "should skip trivia and keep token positions" (fun () ->
      let cursor = cursor "a -- comment\n  {- block -} b" in
      assert_eq ~expected:Lex.Name (Cursor.kind cursor);
      let first = Cursor.take cursor in
      let second = Cursor.take cursor in
      equal_string ~expected:"a" (Lex.text cursor.tokens first);
      equal_string ~expected:"b" (Lex.text cursor.tokens second);
      assert_eq ~expected:Lex.End (Cursor.kind cursor);
      assert_eq ~expected:(true, true)
        (Cursor.begins_line cursor 0, Cursor.begins_line cursor 1);
      equal_int ~expected:15 (Cursor.column_at cursor 1));
  it "should preserve the line flag and every bit of an index" (fun () ->
      let entries = Cursor.Entries.create 3 in
      List.iter
        (fun starts_line ->
          List.iteri
            (fun position index ->
              Cursor.Entries.write entries position index starts_line;
              equal_int ~expected:index (Cursor.Entries.token entries position);
              assert_eq ~expected:starts_line
                (Cursor.Entries.begins_line entries position))
            [ 0; 1; 0x7fff_ffff ])
        [ false; true ]);
  it "should preserve significant token positions and EOF after packing"
    (fun () ->
      let cursor = cursor "a.b -- comment\r\n{-\n comment -}\t c d\n" in
      List.iteri
        (fun position (spelling, starts_line, adjacent) ->
          let token = Cursor.token_at cursor position in
          equal_string ~expected:spelling (Lex.text cursor.tokens token);
          assert_eq ~expected:starts_line (Cursor.begins_line cursor position);
          assert_eq ~expected:adjacent (Cursor.adjacent cursor position))
        [
          ("a", true, true);
          (".", false, true);
          ("b", false, false);
          ("c", true, false);
          ("d", false, false);
        ];
      equal_int ~expected:5 cursor.count;
      assert_eq ~expected:Lex.End (Cursor.raw_kind cursor cursor.count);
      equal_int ~expected:1 (Cursor.column_at cursor cursor.count);
      assert_eq ~expected:false (Cursor.begins_line cursor cursor.count));
  it "should split blocks at their column" (fun () ->
      let cursor = cursor "a b\n  c\nd\n  e f\ng" in
      assert_eq ~expected:[ 3; 3; 1 ] (Cursor.block cursor words));
  it "should close a block at a shallower line" (fun () ->
      let cursor = cursor "top\n  x\n  y z\nnext" in
      ignore (Cursor.take cursor);
      cursor.indent <- 1;
      assert_eq ~expected:[ 1; 2 ] (Cursor.block cursor words);
      equal_string ~expected:"next"
        (Lex.text cursor.tokens (Cursor.take cursor)));
  it "should leave a block at or left of its parent empty" (fun () ->
      let sibling = cursor "top\nnext" in
      ignore (Cursor.take sibling);
      sibling.indent <- 1;
      assert_eq ~expected:[] (Cursor.block sibling words);
      let ended = cursor "top" in
      ignore (Cursor.take ended);
      assert_eq ~expected:[] (Cursor.block ended words));
  it "should end items at semicolons and closing delimiters" (fun () ->
      let stop_at_semicolon (cursor : Cursor.cursor) =
        let count = ref 0 in
        while
          Cursor.kind cursor <> Lex.End && Cursor.kind cursor <> Lex.Semicolon
        do
          ignore (Cursor.take cursor);
          incr count
        done;
        !count
      in
      let separated = cursor "a b ; c ; d e f" in
      assert_eq ~expected:[ 2; 1; 3 ] (Cursor.block separated stop_at_semicolon);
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
      assert_eq ~expected:[ 1 ] (Cursor.block cursor stop_at_paren);
      assert_eq ~expected:Lex.Right_paren (Cursor.kind cursor));
  it "should report the offending token of a failed expectation" (fun () ->
      let cursor = cursor "a b" in
      Cursor.expect_word cursor "a";
      (match Cursor.expect cursor Lex.Colon with
      | () -> fail "a missing colon was accepted"
      | exception Concrete.Error { token; message } ->
          equal_string ~expected:"b" (Lex.text cursor.tokens token);
          equal_string ~expected:"expected colon" message);
      assert_eq ~expected:false (Cursor.accept cursor Lex.Colon);
      assert_eq ~expected:true (Cursor.word cursor "b"));
  it "should bound work and nesting" (fun () ->
      let cursor = cursor ~max_nodes:2 ~max_depth:1 "a" in
      Cursor.spend cursor;
      Cursor.spend cursor;
      raises ~expected:"Concrete.Resource_exhausted"
        ~matches:(function Concrete.Resource_exhausted -> true | _ -> false)
        (fun () -> Cursor.spend cursor);
      Cursor.enter cursor;
      raises ~expected:"Concrete.Resource_exhausted"
        ~matches:(function Concrete.Resource_exhausted -> true | _ -> false)
        (fun () -> Cursor.enter cursor);
      Cursor.leave cursor;
      Cursor.enter cursor;
      invalid_argument (fun () ->
          ignore
            (Cursor.cursor_of ~max_depth:(-1) (Lex.scan (Source.of_string "")))))
