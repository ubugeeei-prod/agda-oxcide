open Test_support
open Sexp

let failed message run =
  raises ~expected:("the error " ^ message)
    ~matches:(function
      | Error { message = found; _ } -> found = message | _ -> false)
    (fun () -> ignore (run ()))

let failed_at position run =
  raises
    ~expected:(Printf.sprintf "an error at %d" position)
    ~matches:(function
      | Error { position = found; _ } -> found = position | _ -> false)
    (fun () -> ignore (run ()))

let exhausted run =
  raises ~expected:"resource exhaustion"
    ~matches:(function Resource_exhausted -> true | _ -> false)
    (fun () -> ignore (run ()))

let atoms_and_groups_are_read_in_order () =
  require (parse "abc" = Atom "abc") "a bare atom";
  require (parse "()" = Group []) "an empty group";
  require
    (parse "(library (name x) (libraries a b))"
    = Group
        [
          Atom "library";
          Group [ Atom "name"; Atom "x" ];
          Group [ Atom "libraries"; Atom "a"; Atom "b" ];
        ])
    "a nested group";
  require
    (parse "(a(b)c)" = Group [ Atom "a"; Group [ Atom "b" ]; Atom "c" ])
    "parentheses end atoms"

let quoted_atoms_keep_their_bytes () =
  require (parse {|"a b"|} = Atom "a b") "a space";
  require (parse {|"(x) ; y"|} = Atom "(x) ; y") "delimiters inside quotes";
  require (parse {|"say \"hi\""|} = Atom {|say "hi"|}) "an escaped quote";
  require (parse {|"a\\b"|} = Atom {|a\b|}) "an escaped backslash";
  require (parse {|""|} = Atom "") "the empty atom";
  require
    (parse {|(a"b"c)|} = Group [ Atom "a"; Atom "b"; Atom "c" ])
    "a quote ends a bare atom"

let whitespace_and_comments_separate_values () =
  require
    (parse " \t\n( a ; the rest ) is ignored\n b )\r\n"
    = Group [ Atom "a"; Atom "b" ])
    "a comment inside a group";
  require (parse "; leading\nx ; trailing" = Atom "x") "comments around a value";
  require (parse_many "" = []) "the empty input";
  require (parse_many "; only a comment" = []) "only a comment"

let a_file_is_a_sequence_of_values () =
  require
    (parse_many "(a) b\n(c d)"
    = [ Group [ Atom "a" ]; Atom "b"; Group [ Atom "c"; Atom "d" ] ])
    "three values";
  failed "more than one value" (fun () -> parse "a b");
  failed "no value" (fun () -> parse " ; nothing\n")

let malformed_input_is_an_error_at_its_position () =
  failed "unexpected closing parenthesis" (fun () -> parse ")");
  failed_at 3 (fun () -> parse "(a))");
  failed "unclosed group" (fun () -> parse "(a (b)");
  (* The innermost unclosed group is reported. *)
  failed_at 3 (fun () -> parse "(a (b");
  failed "unterminated quoted atom" (fun () -> parse {|(a "b)|});
  failed_at 3 (fun () -> parse {|(a "b)|});
  failed "incomplete escape" (fun () -> parse {|"a\|})

let nesting_and_size_are_bounded () =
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
  equal_int ~expected:deep (depth_of 0 (parse ~max_depth:deep (nested deep)))

let () =
  describe "sexp"
    [
      it "should ensure that atoms and groups are read in order"
        atoms_and_groups_are_read_in_order;
      it "should ensure that quoted atoms keep their bytes"
        quoted_atoms_keep_their_bytes;
      it "should ensure that whitespace and comments separate values"
        whitespace_and_comments_separate_values;
      it "should ensure that a file is a sequence of values"
        a_file_is_a_sequence_of_values;
      it "should ensure that malformed input is an error at its position"
        malformed_input_is_an_error_at_its_position;
      it "should ensure that nesting and size are bounded"
        nesting_and_size_are_bounded;
    ]
