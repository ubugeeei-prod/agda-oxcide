let describe, assert_eq, equal_int = Test.(describe, assert_eq, equal_int)
let raises, fail = Test.(raises, fail)

open Sexp

let () =
  describe "sexp" @@ fun it ->
  let failed message run =
    raises ~expected:("the error " ^ message)
      ~matches:(function
        | Error { message = found; _ } -> found = message | _ -> false)
      (fun () -> ignore (run ()))
  in
  it "should ensure that atoms and groups are read in order" (fun () ->
      assert_eq ~expected:(Atom "abc") (parse "abc");
      assert_eq ~expected:(Group []) (parse "()");
      assert_eq
        ~expected:
          (Group
             [
               Atom "library";
               Group [ Atom "name"; Atom "x" ];
               Group [ Atom "libraries"; Atom "a"; Atom "b" ];
             ])
        (parse "(library (name x) (libraries a b))");
      (* Parentheses end atoms. *)
      assert_eq
        ~expected:(Group [ Atom "a"; Group [ Atom "b" ]; Atom "c" ])
        (parse "(a(b)c)"));
  it "should ensure that quoted atoms keep their bytes" (fun () ->
      assert_eq ~expected:(Atom "a b") (parse {|"a b"|});
      assert_eq ~expected:(Atom "(x) ; y") (parse {|"(x) ; y"|});
      assert_eq ~expected:(Atom {|say "hi"|}) (parse {|"say \"hi\""|});
      assert_eq ~expected:(Atom {|a\b|}) (parse {|"a\\b"|});
      assert_eq ~expected:(Atom "") (parse {|""|});
      (* A quote ends a bare atom. *)
      assert_eq
        ~expected:(Group [ Atom "a"; Atom "b"; Atom "c" ])
        (parse {|(a"b"c)|}));
  it "should ensure that whitespace and comments separate values" (fun () ->
      assert_eq
        ~expected:(Group [ Atom "a"; Atom "b" ])
        (parse " \t\n( a ; the rest ) is ignored\n b )\r\n");
      assert_eq ~expected:(Atom "x") (parse "; leading\nx ; trailing");
      assert_eq ~expected:[] (parse_many "");
      assert_eq ~expected:[] (parse_many "; only a comment"));
  it "should ensure that a file is a sequence of values" (fun () ->
      assert_eq
        ~expected:[ Group [ Atom "a" ]; Atom "b"; Group [ Atom "c"; Atom "d" ] ]
        (parse_many "(a) b\n(c d)");
      failed "more than one value" (fun () -> parse "a b");
      failed "no value" (fun () -> parse " ; nothing\n"));
  it "should ensure that malformed input is an error at its position" (fun () ->
      let failed_at position run =
        raises
          ~expected:(Printf.sprintf "an error at %d" position)
          ~matches:(function
            | Error { position = found; _ } -> found = position | _ -> false)
          (fun () -> ignore (run ()))
      in
      failed "unexpected closing parenthesis" (fun () -> parse ")");
      failed_at 3 (fun () -> parse "(a))");
      failed "unclosed group" (fun () -> parse "(a (b)");
      (* The innermost unclosed group is reported. *)
      failed_at 3 (fun () -> parse "(a (b");
      failed "unterminated quoted atom" (fun () -> parse {|(a "b)|});
      failed_at 3 (fun () -> parse {|(a "b)|});
      failed "incomplete escape" (fun () -> parse {|"a\|}));
  it "should ensure that nesting and size are bounded" (fun () ->
      let exhausted run =
        raises ~expected:"resource exhaustion"
          ~matches:(function Resource_exhausted -> true | _ -> false)
          (fun () -> ignore (run ()))
      in
      let nested depth = String.make depth '(' ^ String.make depth ')' in
      ignore (parse ~max_depth:3 (nested 3));
      exhausted (fun () -> parse ~max_depth:3 (nested 4));
      ignore (parse ~max_values:3 "(a b)");
      exhausted (fun () -> parse ~max_values:3 "(a b c)");
      (* Closing a group gives its depth back to the groups after it. *)
      ignore (parse_many ~max_depth:1 "(a) (b) (c)");
      exhausted (fun () -> parse_many ~max_depth:1 "(a) ((b))");
      (* Quoted atoms are values too. *)
      exhausted (fun () -> parse ~max_values:2 {|("a" "b")|});
      (* The documented defaults: 256 levels and one million values. *)
      ignore (parse (nested 256));
      exhausted (fun () -> parse (nested 257));
      let values count =
        "(" ^ String.concat " " (List.init (count - 1) (fun _ -> "a")) ^ ")"
      in
      ignore (parse (values 1_000_000));
      exhausted (fun () -> parse (values 1_000_001));
      (* Depth is not recursion: far deeper than any call stack would allow. *)
      let deep = 200_000 in
      let rec depth_of count = function
        | Group [ inner ] -> depth_of (count + 1) inner
        | Group [] -> count + 1
        | _ -> fail "unexpected shape"
      in
      equal_int ~expected:deep
        (depth_of 0 (parse ~max_depth:deep (nested deep))))
