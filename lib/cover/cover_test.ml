let describe, assert_eq = Test.(describe, assert_eq)
let require, raises, invalid_argument = Test.(require, raises, invalid_argument)
let failf = Test.failf

let () =
  describe "cover" @@ fun it ->
  let key = "lib/a/a.ml" in
  let instrument ?skip source =
    Cover.instrument ~key ?skip source (Cover.plan source)
  in
  (* The program after the prelude, with the hit of point n written [#n]. *)
  let wrapped ?skip source =
    let text = (instrument ?skip source).text in
    let name = "__agx_hit_" ^ Digest.to_hex (Digest.string key) ^ " " in
    let length = String.length name in
    let start =
      let rec terminator index =
        if String.equal (String.sub text index 3) ";; " then index + 3
        else terminator (index + 1)
      in
      if String.length text > String.length source then terminator 0 else 0
    in
    let output = Buffer.create (String.length text) in
    let rec go index =
      if index >= String.length text then ()
      else if
        index + length <= String.length text
        && String.equal (String.sub text index length) name
      then (
        Buffer.add_char output '#';
        go (index + length))
      else (
        Buffer.add_char output text.[index];
        go (index + 1))
    in
    go start;
    Buffer.contents output
  in
  let text = assert_eq ~show:Fun.id in
  let strings = assert_eq ~show:(String.concat " | ") in
  let numbers =
    assert_eq ~show:(fun values ->
        String.concat " " (List.map string_of_int values))
  in
  let pairs =
    assert_eq ~show:(fun values ->
        String.concat " "
          (List.map
             (fun (left, right) -> Printf.sprintf "%d:%d" left right)
             values))
  in
  let outcomes source =
    List.filter_map
      (fun (point : Cover.point) -> point.outcome)
      (Cover.plan source).points
  in

  it "should count a function body and both arms of an if" (fun () ->
      let source = "let f x = if x then 1 else 2\n" in
      text ~expected:"let f x = (#0; if x then (#1; 1) else (#2; 2))\n"
        (wrapped source);
      strings ~expected:[ "then"; "else" ] (outcomes source));
  it "should add the else that an if leaves out" (fun () ->
      let source = "let f r x = if x then incr r\n" in
      text ~expected:"let f r x = (#0; if x then (#1; incr r) else (#2))\n"
        (wrapped source);
      strings ~expected:[ "then"; "else, not written" ] (outcomes source));
  it "should give each if of a chain its own else" (fun () ->
      text
        ~expected:
          "let f r a b = (#0; if a then (#1; if b then (#2; incr r) else (#3)) \
           else (#4))\n"
        (wrapped "let f r a b = if a then if b then incr r\n"));
  it "should count the arms of a match with more than one case" (fun () ->
      let source = "let g x = match x with A -> 1 | B -> 2\n" in
      text
        ~expected:"let g x = (#0; match x with A -> (#1; 1) | B -> (#2; 2))\n"
        (wrapped source);
      strings ~expected:[ "case"; "case" ] (outcomes source);
      text ~expected:"let f = function A -> (#0; 1) | B -> (#1; 2)\n"
        (wrapped "let f = function A -> 1 | B -> 2\n"));
  it "should count a single case as what follows its scrutinee" (fun () ->
      text ~expected:"let h p = (#0; match p with a, b -> a + b)\n"
        (wrapped "let h p = match p with a, b -> a + b\n");
      let source = "let h x = match g x with a, b -> a + b\n" in
      text ~expected:"let h x = (#0; match g x with a, b -> (#1; a + b))\n"
        (wrapped source);
      strings ~expected:[] (outcomes source);
      text ~expected:"let f = function x -> (#0; x)\n"
        (wrapped "let f = function x -> x\n"));
  it "should count every handler of a try" (fun () ->
      let source = "let f x = try g x with Not_found -> 0\n" in
      text ~expected:"let f x = (#0; try g x with Not_found -> (#1; 0))\n"
        (wrapped source);
      strings ~expected:[ "handler" ] (outcomes source));
  it "should tell both ways of a short-circuit operator apart" (fun () ->
      let conjunction = "let f a b = a && b\n" in
      text
        ~expected:
          "let f a b = (#0; (if a then true else (#1; false)) && (#2; b))\n"
        (wrapped conjunction);
      strings ~expected:[ "&& left false"; "&& right" ] (outcomes conjunction);
      let disjunction = "let g a b = a || b\n" in
      text
        ~expected:
          "let g a b = (#0; (if a then (#1; true) else false) || (#2; b))\n"
        (wrapped disjunction);
      strings ~expected:[ "|| left true"; "|| right" ] (outcomes disjunction));
  it "should count what follows a step that may raise" (fun () ->
      text ~expected:"let f r = (#0; incr r; (#1; !r))\n"
        (wrapped "let f r = incr r; !r\n");
      text ~expected:"let f x = (#0; let y = g x in (#1; y))\n"
        (wrapped "let f x = let y = g x in y\n");
      text ~expected:"let f x = (#0; let* y = g x in (#1; h y))\n"
        (wrapped "let f x = let* y = g x in h y\n"));
  it "should keep a let that only builds a value in its region" (fun () ->
      text ~expected:"let f x = (#0; let y = x, [ x ] in y)\n"
        (wrapped "let f x = let y = x, [ x ] in y\n");
      text ~expected:"let f x = (#0; let g y = (#1; y) in g x)\n"
        (wrapped "let f x = let g y = y in g x\n");
      (* Arrays and records of values, with or without a base, build a value
         too; one that calls a function may raise. *)
      text ~expected:"let f x = (#0; let y = [| x; 1 |] in y)\n"
        (wrapped "let f x = let y = [| x; 1 |] in y\n");
      text ~expected:"let f x = (#0; let y = { x with a = 1 } in y)\n"
        (wrapped "let f x = let y = { x with a = 1 } in y\n");
      text ~expected:"let f x = (#0; let y = { a = g x } in (#1; y))\n"
        (wrapped "let f x = let y = { a = g x } in y\n"));
  it "should count the body of a loop as an outcome" (fun () ->
      let source = "let f n r = for i = 1 to n do r := i done\n" in
      text ~expected:"let f n r = (#0; for i = 1 to n do (#1; r := i) done)\n"
        (wrapped source);
      strings ~expected:[ "loop body" ] (outcomes source);
      text ~expected:"let f r = (#0; while !r > 0 do (#1; decr r) done)\n"
        (wrapped "let f r = while !r > 0 do decr r done\n"));
  it "should count a lazy body where it is forced" (fun () ->
      text ~expected:"let f x = (#0; lazy (#1; (g x)))\n"
        (wrapped "let f x = lazy (g x)\n"));
  it "should keep a curried function whole" (fun () ->
      text ~expected:"let k = fun x -> fun y -> (#0; x + y)\n"
        (wrapped "let k = fun x -> fun y -> x + y\n");
      text ~expected:"let k ?(n = g ()) x = (#0; n + x)\n"
        (wrapped "let k ?(n = g ()) x = n + x\n"));
  it "should wrap an expression together with its attributes" (fun () ->
      text ~expected:"let f x = (#0; g (stack_ x) [@nontail])\n"
        (wrapped "let f x = g (stack_ x) [@nontail]\n");
      text
        ~expected:
          "let f r c = (#0; if c then (#1; incr r [@nontail]) else (#2))\n"
        (wrapped "let f r c = if c then incr r [@nontail]\n"));
  it "should count top-level computations and no constants" (fun () ->
      text
        ~expected:
          "let table = [ 1; 2 ]\n\
           let size = (#0; List.length table)\n\
           let () = (#1; print_int size)\n\
           ;;\n\
           (#2; print_newline ())\n"
        (wrapped
           "let table = [ 1; 2 ]\n\
            let size = List.length table\n\
            let () = print_int size\n\
            ;;\n\
            print_newline ()\n"));
  it "should leave the right side of a recursive value alone" (fun () ->
      let source = "let rec x = make ()\n" in
      text ~expected:source (instrument source).text);
  it "should leave out code that control never reaches" (fun () ->
      text
        ~expected:"let f = function Some x -> (#0; x) | None -> assert false\n"
        (wrapped "let f = function Some x -> x | None -> assert false\n");
      text ~expected:"let f (x : empty) = (#0; match x with _ -> .)\n"
        (wrapped "let f (x : empty) = match x with _ -> .\n"));
  it "should leave out marked expressions and bindings" (fun () ->
      List.iter
        (fun source ->
          text ~expected:source (instrument source).text;
          pairs ~expected:[] (Cover.plan source).lines)
        [
          "let[@no_coverage] g x = if x then 1 else 2\n";
          "let h x = (if x then 1 else 2) [@no_coverage]\n";
          "let () = main () [@@no_coverage]\n";
          "print_newline () [@@no_coverage]\n";
        ];
      text ~expected:"let f x = (#0; let[@no_coverage] y = g x in (#1; y))\n"
        (wrapped "let f x = let[@no_coverage] y = g x in y\n"));
  it "should give a line to the first expression that starts on it" (fun () ->
      pairs
        ~expected:[ (2, 0); (3, 1); (4, 2) ]
        (Cover.plan "let f x =\n  if x then\n    1\n  else 2\n").lines;
      pairs ~expected:[ (1, 0) ] (Cover.plan "let f x = x + 1\n").lines;
      pairs
        ~expected:[ (5, 0); (6, 1) ]
        (Cover.plan
           "type t = A | B\n\n\
            (* note *)\n\
            let f = function\n\
           \  | A -> 1\n\
           \  | B -> 2\n")
          .lines);
  it "should place a point at its line and byte column" (fun () ->
      match (Cover.plan "let f x =\n  g   x\n").points with
      | [ point ] ->
          assert_eq ~expected:2 point.line;
          assert_eq ~expected:2 point.column;
          assert_eq ~expected:(12, 17) (point.span.start, point.span.stop);
          assert_eq ~expected:None point.parent
      | points -> failf "expected one point, found %d" (List.length points));
  it "should record the region that a point lies in" (fun () ->
      assert_eq
        ~expected:[ None; Some 0; Some 1; Some 1; Some 0 ]
        (List.map
           (fun (point : Cover.point) -> point.parent)
           (Cover.plan "let f x y = if x then y && x else y\n").points));
  it "should keep every line of the source on its line" (fun () ->
      let source =
        "(* head *)\nopen Stdlib\n\nlet f x =\n  if x then 1\n  else 2\n"
      in
      let result = instrument source in
      let lines text = List.length (String.split_on_char '\n' text) in
      assert_eq ~expected:(lines source) (lines result.text);
      require
        (String.starts_with ~prefix:"let __agx_cover_" result.text)
        "the prelude does not come first";
      require
        (String.ends_with ~suffix:"else (#2; 2))\n" (wrapped source))
        (wrapped source));
  it "should write a record under the key when the program exits" (fun () ->
      let program = (instrument "let f x = x\n").text in
      let contains part =
        let length = String.length part in
        let rec find index =
          index + length <= String.length program
          && (String.equal (String.sub program index length) part
             || find (index + 1))
        in
        find 0
      in
      require (contains "Stdlib.at_exit") "no exit hook";
      require (contains "\"AGX_COVER\"") "no destination";
      require (contains "\"lib/a/a.ml \"") "no key";
      require (contains "Stdlib.Bytes.make 1 '0'") "wrong record length";
      text ~expected:"AGX_COVER" Cover.variable);
  it "should return a source without points unchanged" (fun () ->
      let source = "type t = A | B\nlet a = 1\nlet f = g\n" in
      let result = instrument source in
      text ~expected:source result.text;
      assert_eq ~expected:0 (List.length result.regions));
  it "should refuse a key that would split a record" (fun () ->
      List.iter
        (fun key ->
          invalid_argument (fun () ->
              ignore
                (Cover.instrument ~key "let f x = x\n"
                   (Cover.plan "let f x = x\n"))))
        [ "lib/a b.ml"; "lib/a\nb.ml"; "lib/a\rb.ml" ]);
  it "should report malformed sources" (fun () ->
      raises ~expected:"Cover.Syntax_error"
        ~matches:(function Cover.Syntax_error _ -> true | _ -> false)
        (fun () -> ignore (Cover.plan "let = in")));
  it "should leave out the points that are skipped" (fun () ->
      let source = "let f x = if x then 1 else 2\n" in
      text ~expected:"let f x = (#0; if x then 1 else (#2; 2))\n"
        (wrapped ~skip:(fun id -> id = 1) source);
      let result = instrument ~skip:(fun id -> id <> 2) source in
      numbers ~expected:[ 2 ] (List.map fst result.regions);
      text ~expected:source (instrument ~skip:(fun _ -> true) source).text);
  it "should name the bytes of each wrapper in the program" (fun () ->
      let result = instrument "let f x = if x then 1 else 2\n" in
      numbers ~expected:[ 1; 2; 0 ] (List.map fst result.regions);
      List.iter
        (fun (id, (span : Cover.span)) ->
          let wrapper =
            String.sub result.text span.start (span.stop - span.start)
          in
          require
            (String.starts_with ~prefix:"(__agx_hit_" wrapper
            && String.ends_with ~suffix:")" wrapper)
            (Printf.sprintf "point %d: %s" id wrapper))
        result.regions);
  it "should instrument every form to valid syntax" (fun () ->
      let source =
        "let f ~a ?(b = 1) x r : int =\n\
        \  let total = a + b in\n\
        \  (if x > total && (r.contents = 0 || not (x < 2)) then incr r\n\
        \   else if x = 0 then (decr r; r := 3));\n\
        \  (try check x with Failure _ | Not_found -> ());\n\
        \  let rec loop i = if i = 0 then 0 else loop (i - 1) in\n\
        \  match loop x with\n\
        \  | 0 when a > 0 -> exclave_ stack_ (ref 0)\n\
        \  | n -> (fun y -> y + n) !r\n\n\
         module M = struct\n\
        \  let g = function #(a, b) -> a +. b\n\
        \  let h = lazy (f ~a:1 2 (ref 0))\n\
         end\n"
      in
      let result = instrument source in
      (match Parse.implementation (Lexing.from_string result.text) with
      | _ -> ()
      | exception error ->
          failf "instrumented text does not parse: %s\n%s"
            (Printexc.to_string error) result.text);
      assert_eq
        ~expected:(List.length (Cover.plan source).points)
        (List.length result.regions));
  it "should count the lines and outcomes that a run reached" (fun () ->
      let source = "let f x =\n  if x then\n    1\n  else 2\n" in
      let plan = Cover.plan source in
      let result = Cover.instrument ~key source plan in
      let report = Cover.report plan result ~hit:(fun id -> id < 2) in
      assert_eq ~expected:(3, 2) (report.lines, report.lines_hit);
      assert_eq ~expected:(2, 1) (report.outcomes, report.outcomes_hit);
      numbers ~expected:[ 4 ] report.missed_lines;
      pairs
        ~expected:[ (4, 7) ]
        (List.map
           (fun (point : Cover.point) -> (point.line, point.column))
           report.missed_outcomes);
      let nothing = Cover.report plan result ~hit:(fun _ -> false) in
      assert_eq ~expected:(0, 0) (nothing.lines_hit, nothing.outcomes_hit);
      numbers ~expected:[ 2; 3; 4 ] nothing.missed_lines;
      numbers ~expected:[ 1; 2 ]
        (List.map
           (fun (point : Cover.point) -> point.id)
           nothing.missed_outcomes));
  it "should give the lines of a skipped region to the one around it" (fun () ->
      let source = "let f x =\n  if x then\n    1\n  else 2\n" in
      let plan = Cover.plan source in
      let skipped =
        Cover.instrument ~key ~skip:(fun id -> id = 2) source plan
      in
      let report = Cover.report plan skipped ~hit:(fun id -> id = 0) in
      assert_eq ~expected:(3, 2) (report.lines, report.lines_hit);
      numbers ~expected:[ 3 ] report.missed_lines;
      assert_eq ~expected:(1, 0) (report.outcomes, report.outcomes_hit);
      let unwrapped = Cover.instrument ~key ~skip:(fun _ -> true) source plan in
      let report = Cover.report plan unwrapped ~hit:(fun _ -> true) in
      assert_eq ~expected:(0, 0) (report.lines, report.outcomes));
  it "should read a record as a key and its hits" (fun () ->
      assert_eq
        ~expected:(Some ("lib/a/a.ml", "0101"))
        (Cover.record "lib/a/a.ml 0101");
      List.iter
        (fun line -> assert_eq ~expected:None (Cover.record line))
        [ ""; "lib/a/a.ml"; "lib/a/a.ml "; " 0101"; "a 01x1"; "a 01 01" ]);
  it "should join the hits of two runs of one program" (fun () ->
      assert_eq ~expected:(Some "0111") (Cover.union "0101" "0011");
      assert_eq ~expected:(Some "0000") (Cover.union "0000" "0000");
      assert_eq ~expected:(Some "") (Cover.union "" "");
      assert_eq ~expected:None (Cover.union "01" "011"));
  it "should collapse consecutive numbers into runs" (fun () ->
      pairs ~expected:[] (Cover.ranges []);
      pairs ~expected:[ (4, 4) ] (Cover.ranges [ 4 ]);
      pairs
        ~expected:[ (1, 3); (5, 5); (8, 9) ]
        (Cover.ranges [ 1; 2; 3; 5; 8; 9 ]))
