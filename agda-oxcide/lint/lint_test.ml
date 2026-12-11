let describe, require, equal_int = Test.(describe, require, equal_int)
let fail, invalid_argument, assert_eq = Test.(fail, invalid_argument, assert_eq)

let () =
  describe "lint" @@ fun it ->
  let inspect ?max_diagnostics text =
    text |> Source.of_string |> Lex.scan |> Lint.inspect ?max_diagnostics
  in
  it "should share token origins between diagnostics and fixes" (fun () ->
      let report = inspect "λ  \r\n?" in
      equal_int ~expected:3 report.total;
      match report.diagnostics with
      | [ trailing; goal; newline ] ->
          require
            (trailing.code = Lint.Trailing_whitespace)
            "trailing space diagnostic changed";
          equal_int ~expected:2 trailing.column;
          require (Option.is_some trailing.fix) "fmt fix missing";
          require
            (goal.code = Lint.Visible_goal && goal.fix = None)
            "goal became an automatic proof";
          equal_int ~expected:2 goal.line;
          require
            (newline.code = Lint.Missing_final_newline)
            "EOF diagnostic changed"
      | _ -> fail "expected ordered trailing, goal, and newline diagnostics");
  it "should never report dirty input as clean after truncation" (fun () ->
      let report = inspect ~max_diagnostics:0 "x " in
      equal_int ~expected:0 (List.length report.diagnostics);
      equal_int ~expected:2 report.total;
      equal_int ~expected:2 report.omitted;
      require (not (Lint.clean report)) "truncated diagnostics became clean");
  it "should find no false goals in opaque tokens" (fun () ->
      require
        (Lint.clean (inspect "\"?\"\n-- ?\n{- ? -}\n"))
        "opaque question mark became a goal";
      let tokens = Lex.scan (Source.of_string "x  ") in
      require
        (Lint.clean (inspect (Fmt.render tokens)))
        "fmt fixes left style diagnostics");
  it "should reject a negative diagnostic limit" (fun () ->
      invalid_argument (fun () -> ignore (inspect ~max_diagnostics:(-1) "x")));
  it "should report tab-stop columns, goals, and exact fixes in order"
    (fun () ->
      let report =
        inspect "\tλ \t\r\n\ta\tb  \n{! hole !}\n\xce\xb1 ?\t\n{- c -}  \nend"
      in
      let code = function
        | Lint.Trailing_whitespace -> "trailing"
        | Lint.Missing_final_newline -> "final-newline"
        | Lint.Visible_goal -> "goal"
      in
      let fix = function
        | None -> "none"
        | Some (edit : Fmt.edit) ->
            Printf.sprintf "token=%d start=%d removed=%d inserted=%S" edit.token
              edit.start edit.removed edit.inserted
      in
      let rendered =
        report.diagnostics
        |> List.map (fun (diagnostic : Lint.diagnostic) ->
               Printf.sprintf "%d:%d %s [%d+%d] %s; fix %s\n" diagnostic.line
                 diagnostic.column (code diagnostic.code) diagnostic.start
                 diagnostic.length diagnostic.message (fix diagnostic.fix))
        |> String.concat ""
      in
      Snap.check ~file:".snap/diagnostics.snap"
        ~path:"agda-oxcide/lint/.snap/diagnostics.snap"
        (Printf.sprintf "total=%d omitted=%d\n%s" report.total report.omitted
           rendered));
  it "should count omitted diagnostics beyond the retained prefix" (fun () ->
      let report = inspect ~max_diagnostics:1 "? ?  \n?" in
      equal_int ~expected:1 (List.length report.diagnostics);
      equal_int ~expected:5 report.total;
      equal_int ~expected:4 report.omitted;
      require (not (Lint.clean report)) "omitted diagnostics became clean");
  it "should count columns inside a whitespace run kept before trailing blanks"
    (fun () ->
      let report = inspect "x\t\xc2\xa0 \n" in
      match report.diagnostics with
      | [ trailing ] ->
          assert_eq ~expected:Lint.Trailing_whitespace trailing.code;
          equal_int ~expected:4 trailing.start;
          equal_int ~expected:1 trailing.length;
          equal_int ~expected:10 trailing.column
      | _ -> fail "expected one trailing whitespace diagnostic")
