open Test_support

let live_views_consume_split_lines_once () =
  let out = Buffer.create 64 in
  let progress =
    Progress.create ~mode:Rich ~interactive:false ~write:(fun text ->
        Buffer.add_string out text)
  in
  Progress.start progress "Native behavior";
  expect (Buffer.length out > 0) |> to_equal true;
  Progress.feed progress Exec.Stdout "core: 12 named ca";
  Progress.feed progress Exec.Stdout
    "ses passed\nparse: 16 named cases passed\n";
  Progress.finish progress;
  let text = Buffer.contents out in
  require (Exec.contains text "core") "a completed suite was not displayed";
  require
    (Exec.contains text "2 suites · 28 tests")
    "split output was double-counted or lost";
  expect (String.contains text '\027') |> to_equal false

let compact_views_keep_phase_progress_without_case_noise () =
  let out = Buffer.create 64 in
  let progress =
    Progress.create ~mode:Compact ~interactive:false ~write:(fun text ->
        Buffer.add_string out text)
  in
  Progress.start progress "Native behavior";
  Progress.feed progress Exec.Stdout
    "test: core / should preserve values\ncore: 12 named cases passed\n";
  Progress.finish progress;
  let text = Buffer.contents out in
  expect (Exec.contains text "should preserve values") |> to_equal false;
  require
    (Exec.contains text "1 suite · 12 tests")
    "the compact summary lost test counts"

let case_progress_is_interactive_only () =
  let out = Buffer.create 64 in
  let progress =
    Progress.create ~mode:Rich ~interactive:true ~write:(fun text ->
        Buffer.add_string out text)
  in
  Progress.start progress "Native behavior";
  Progress.feed progress Exec.Stdout "test: core / should preserve values\n";
  require
    (Exec.contains (Buffer.contents out) "should preserve values")
    "the running case was hidden";
  Progress.finish progress

let partial_lines_from_different_streams_remain_separate () =
  let out = Buffer.create 64 in
  let progress =
    Progress.create ~mode:Rich ~interactive:false ~write:(fun text ->
        Buffer.add_string out text)
  in
  Progress.start progress "Native behavior";
  Progress.feed progress Exec.Stdout "core: 2 named ";
  Progress.feed progress Exec.Stderr "parse: 3 named cases passed\n";
  Progress.feed progress Exec.Stdout "cases passed\n";
  Progress.finish progress;
  expect (Exec.contains (Buffer.contents out) "2 suites · 5 tests")
  |> to_equal true

let failures_clear_the_running_case_without_a_success_summary () =
  let out = Buffer.create 64 in
  let progress =
    Progress.create ~mode:Rich ~interactive:true ~write:(fun text ->
        Buffer.add_string out text)
  in
  Progress.start progress "Native behavior";
  Progress.feed progress Exec.Stdout "test: core / should preserve values\n";
  Progress.fail progress;
  let text = Buffer.contents out in
  expect (Exec.contains text "✗ Native behavior") |> to_equal true;
  expect (Exec.contains text "✓ Native behavior") |> to_equal false

let () =
  describe "progress"
    [
      it "should display complete suites as chunks arrive"
        live_views_consume_split_lines_once;
      it "should keep compact output concise and informative"
        compact_views_keep_phase_progress_without_case_noise;
      it "should show current cases on interactive terminals"
        case_progress_is_interactive_only;
      it "should preserve partial lines across separate streams"
        partial_lines_from_different_streams_remain_separate;
      it "should preserve failure status in the terminal view"
        failures_clear_the_running_case_without_a_success_summary;
    ]
