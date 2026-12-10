let describe, expect, to_equal = Test.(describe, expect, to_equal)
let require, equal_int, equal_string = Test.(require, equal_int, equal_string)

let () =
  describe "progress" @@ fun it ->
  it "should display complete suites as chunks arrive" (fun () ->
      let out = Buffer.create 64 in
      let progress =
        Progress.create ~mode:Rich ~interactive:false ~color:false
          ~write:(fun text -> Buffer.add_string out text)
          ()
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
        (Exec.contains text "2 groups · 28 tests")
        "split output was double-counted or lost";
      expect (String.contains text '\027') |> to_equal false);
  it "should keep compact output concise and informative" (fun () ->
      let out = Buffer.create 64 in
      let progress =
        Progress.create ~mode:Compact ~interactive:false ~color:false
          ~write:(fun text -> Buffer.add_string out text)
          ()
      in
      Progress.start progress "Native behavior";
      Progress.feed progress Exec.Stdout
        "test: core / should preserve values\ncore: 12 named cases passed\n";
      Progress.finish progress;
      let text = Buffer.contents out in
      expect (Exec.contains text "should preserve values") |> to_equal false;
      require
        (Exec.contains text "1 group · 12 tests")
        "the compact summary lost test counts");
  it "should show current cases on interactive terminals" (fun () ->
      let out = Buffer.create 64 in
      let progress =
        Progress.create ~mode:Rich ~interactive:true ~color:false
          ~write:(fun text -> Buffer.add_string out text)
          ()
      in
      Progress.start progress "Native behavior";
      Progress.feed progress Exec.Stdout "test: core / should preserve values\n";
      require
        (Exec.contains (Buffer.contents out) "core")
        "the active group was hidden";
      Progress.finish progress);
  it "should preserve partial lines across separate streams" (fun () ->
      let out = Buffer.create 64 in
      let progress =
        Progress.create ~mode:Rich ~interactive:false ~color:false
          ~write:(fun text -> Buffer.add_string out text)
          ()
      in
      Progress.start progress "Native behavior";
      Progress.feed progress Exec.Stdout "core: 2 named ";
      Progress.feed progress Exec.Stderr "parse: 3 named cases passed\n";
      Progress.feed progress Exec.Stdout "cases passed\n";
      Progress.finish progress;
      expect (Exec.contains (Buffer.contents out) "2 groups · 5 tests")
      |> to_equal true);
  it "should preserve failure status in the terminal view" (fun () ->
      let out = Buffer.create 64 in
      let progress =
        Progress.create ~mode:Rich ~interactive:true ~color:false
          ~write:(fun text -> Buffer.add_string out text)
          ()
      in
      Progress.start progress "Native behavior";
      Progress.feed progress Exec.Stdout "test: core / should preserve values\n";
      Progress.fail progress;
      let text = Buffer.contents out in
      expect (Exec.contains text "✗ Native behavior") |> to_equal true;
      expect (Exec.contains text "✓ Native behavior") |> to_equal false);
  it "should keep terminal activity on one bounded line" (fun () ->
      let out = Buffer.create 64 in
      let progress =
        Progress.create ~mode:Rich ~interactive:true ~color:true
          ~write:(fun text -> Buffer.add_string out text)
          ()
      in
      Progress.start progress "Native behavior";
      Buffer.clear out;
      for _ = 1 to 100 do
        Progress.feed progress Exec.Stdout
          ("test: " ^ String.make 500 'g' ^ " / should preserve values\n")
      done;
      let text = Buffer.contents out in
      expect (String.contains text '\n') |> to_equal false;
      expect (Exec.contains text "should preserve values") |> to_equal false;
      expect (Exec.contains text "test:") |> to_equal false;
      expect (Exec.contains text (String.make 29 'g')) |> to_equal false;
      expect (Exec.contains text "\027[36m") |> to_equal true;
      expect (Exec.contains text "\027[0m") |> to_equal true);
  it "should rate-limit progress in redirected output" (fun () ->
      let out = Buffer.create 64 and now = ref 0. in
      let progress =
        Progress.create
          ~clock:(fun () -> !now)
          ~mode:Rich ~interactive:false ~color:false
          ~write:(fun text -> Buffer.add_string out text)
          ()
      in
      Progress.start progress "Native behavior";
      for _ = 1 to 100 do
        Progress.feed progress Exec.Stdout "core: 1 named cases passed\n"
      done;
      now := 1.1;
      Progress.feed progress Exec.Stdout "parse: 2 named cases passed\n";
      Progress.finish progress;
      let text = Buffer.contents out in
      expect (String.split_on_char '\n' text |> List.length) |> to_equal 5;
      expect (Exec.contains text "101 groups · 102 tests") |> to_equal true;
      expect (String.contains text '\027') |> to_equal false);
  it "should honor terminal color preferences" (fun () ->
      let enabled preference ~interactive ~no_color ~term =
        Progress.color_enabled preference ~interactive ~no_color ~term
      in
      expect
        (enabled Auto ~interactive:true ~no_color:false ~term:(Some "xterm"))
      |> to_equal true;
      expect (enabled Auto ~interactive:false ~no_color:false ~term:None)
      |> to_equal false;
      expect (enabled Auto ~interactive:true ~no_color:true ~term:None)
      |> to_equal false;
      expect
        (enabled Auto ~interactive:true ~no_color:false ~term:(Some "dumb"))
      |> to_equal false;
      expect (enabled Never ~interactive:true ~no_color:false ~term:None)
      |> to_equal false;
      expect
        (enabled Always ~interactive:false ~no_color:true ~term:(Some "dumb"))
      |> to_equal true);
  it "should keep compact phase output to one summary" (fun () ->
      let out = Buffer.create 64 in
      let progress =
        Progress.create ~mode:Compact ~interactive:false ~color:false
          ~write:(fun text -> Buffer.add_string out text)
          ()
      in
      Progress.start ~announce:false progress "Check specifications";
      Progress.update progress ~completed:1 ~total:2 "current.agda";
      Progress.finish ~detail:"2 safe specifications" progress;
      let text = Buffer.contents out in
      require
        (Exec.contains text "✓ Check specifications · 2 safe specifications")
        "the phase total disappeared";
      require
        (not (Exec.contains text "current.agda"))
        "compact output leaked activity";
      equal_int ~expected:2 (List.length (String.split_on_char '\n' text)));
  it "should find a failure before subsequent linker output" (fun () ->
      let warnings =
        String.concat "" (List.init 100 (fun _ -> "ld: warning\n"))
      in
      let error = "Fatal error: the compiler test failed\n" in
      let excerpt =
        Progress.failure_excerpt ~limit:80 ~stdout:"test: compiler\n"
          ~stderr:(warnings ^ error ^ warnings)
      in
      require
        (String.starts_with ~prefix:error excerpt)
        "the diagnostic was lost";
      require (String.length excerpt <= 80) "the excerpt exceeded its budget";
      equal_string ~expected:"error: invalid target\n"
        (Progress.failure_excerpt ~limit:80 ~stdout:"error: invalid target\n"
           ~stderr:warnings));
  it "should bound excerpts without splitting UTF-8 code points" (fun () ->
      equal_string ~expected:"seconderr"
        (Progress.failure_excerpt ~limit:9 ~stdout:"first\nsecond" ~stderr:"err");
      equal_string ~expected:"Error: "
        (Progress.failure_excerpt ~limit:8 ~stdout:"Error: λ" ~stderr:"");
      equal_string ~expected:"end"
        (Progress.failure_excerpt ~limit:4 ~stdout:"λend" ~stderr:"");
      equal_string ~expected:""
        (Progress.failure_excerpt ~limit:0 ~stdout:"Error: bad" ~stderr:""))
