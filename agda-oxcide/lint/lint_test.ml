open Test_support

let inspect ?max_diagnostics text =
  text |> Source.of_string |> Lex.scan |> Lint.inspect ?max_diagnostics

let diagnostics_and_fixes_share_token_origins () =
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
  | _ -> fail "expected ordered trailing, goal, and newline diagnostics"

let truncation_never_turns_dirty_input_clean () =
  let report = inspect ~max_diagnostics:0 "x " in
  equal_int ~expected:0 (List.length report.diagnostics);
  equal_int ~expected:2 report.total;
  equal_int ~expected:2 report.omitted;
  require (not (Lint.clean report)) "truncated diagnostics became clean"

let opaque_content_does_not_create_false_goals () =
  require
    (Lint.clean (inspect "\"?\"\n-- ?\n{- ? -}\n"))
    "opaque question mark became a goal";
  let tokens = Lex.scan (Source.of_string "x  ") in
  require
    (Lint.clean (inspect (Fmt.render tokens)))
    "fmt fixes left style diagnostics"

let () =
  describe "lint"
    [
      it "should ensure that diagnostics and fixes share token origins"
        diagnostics_and_fixes_share_token_origins;
      it "should ensure that truncation never makes dirty input clean"
        truncation_never_turns_dirty_input_clean;
      it "should ensure that opaque tokens do not create false goals"
        opaque_content_does_not_create_false_goals;
    ]
