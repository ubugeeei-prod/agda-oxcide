let describe, assert_eq = Test.(describe, assert_eq)
let accepted = Upstream_case.acceptances ~inventory:"accepted.tsv"
let rejected = Upstream_case.rejections ~inventory:"rejected.tsv"
let no_flags _ = false

let () =
  describe "upstream case" @@ fun it ->
  it "should preserve source, dependency and warning order" (fun () ->
      let has_flags = String.equal "Succeed/B.v2.flags" in
      let rows =
        "# selected\n\
         B.v2.agda\tCommon/Z.agda,Common/A.agda\tEmptyField,EmptyGeneralize@2:1\n\n\
         A.agda\n"
      in
      match accepted ~has_flags rows with
      | Ok [ first; second ] ->
          assert_eq ~expected:"Succeed/B.v2.agda" first.source;
          assert_eq ~expected:(Some "Succeed/B.v2.flags") first.flags;
          assert_eq
            ~expected:[ "Common/Z.agda"; "Common/A.agda" ]
            first.dependencies;
          assert_eq
            ~expected:[ "EmptyField"; "EmptyGeneralize@2:1" ]
            (List.map Upstream_case.show_warning first.expected);
          assert_eq ~expected:"Succeed/A.agda" second.source;
          assert_eq ~expected:None second.flags;
          assert_eq ~expected:[] second.dependencies;
          assert_eq ~expected:[] second.expected
      | _ -> Test.fail "expected two accepted cases");
  it "should distinguish grouped and unlocated errors" (fun () ->
      let rows =
        "A.agda\tSummary,Scope.Error\tmissing name\n\
         B.agda\tFirst,Last@unlocated\tunsolved\n"
      in
      match rejected ~has_flags:no_flags rows with
      | Ok [ first; second ] ->
          assert_eq ~expected:"Fail/A.agda" first.source;
          assert_eq ~expected:"missing name"
            (Upstream_case.agx_reason first.expected);
          assert_eq
            ~expected:
              "error: [Summary] followed by error: [Scope.Error] in the \
               selected source"
            (Upstream_case.show_rejection first.expected);
          assert_eq ~expected:"error: [First] followed by error: [Last]"
            (Upstream_case.show_rejection second.expected)
      | _ -> Test.fail "expected two rejected cases");
  it "should stop at the first bad row before probing more flags" (fun () ->
      let paths = ref [] in
      let has_flags path =
        paths := path :: !paths;
        false
      in
      let rows = "A.agda\n\n# bad source\n../B.agda\nC.agda\n" in
      assert_eq
        ~expected:(Error "accepted.tsv:4: expected an upstream Agda filename")
        (accepted ~has_flags rows);
      assert_eq ~expected:[ "Succeed/A.flags" ] !paths);
  it "should reject an empty selection" (fun () ->
      assert_eq ~expected:(Error "rejected.tsv has no cases")
        (rejected ~has_flags:no_flags "# no cases\n  \n"));
  it "should exclude repeated paths from the staged inputs" (fun () ->
      List.iter
        (fun paths ->
          assert_eq
            ~expected:(Error "accepted.tsv:1: duplicate source or dependency")
            (accepted ~has_flags:no_flags ("A.agda\t" ^ paths)))
        [ "Succeed/A.agda"; "X.agda,Y.agda,X.agda" ]);
  it "should select the first unmet warning in inventory order" (fun () ->
      let rows = "A.agda\t\tFirst,Second@1:2,Third\n" in
      match accepted ~has_flags:no_flags rows with
      | Ok [ case ] ->
          let missing output =
            Upstream_case.missing_warning ~source:"A.agda" ~output case.expected
            |> Option.map Upstream_case.show_warning
          in
          let output =
            "A.agda:2.1: warning: -W[no]First\n\
             B.agda:1.2: warning: -W[no]Second\n"
          in
          assert_eq ~expected:(Some "First") (missing "");
          assert_eq ~expected:(Some "Second@1:2") (missing output);
          let output = output ^ "A.agda:1.2-8: warning: -W[no]Second\n" in
          assert_eq ~expected:(Some "Third") (missing output);
          assert_eq ~expected:None
            (missing (output ^ "A.agda:3.1: warning: -W[no]Third\n"))
      | _ -> Test.fail "expected one acceptance");
  it "should match a located group only at the start of the error stream"
    (fun () ->
      match rejected ~has_flags:no_flags "A.agda\tOne,Two\tbad\n" with
      | Ok [ case ] ->
          let matches output =
            Upstream_case.matches_rejection ~source:"A.agda" ~output
              case.expected
          in
          let group = "error: [One]\nA.agda:1.2: error: [Two]\n" in
          assert_eq ~expected:true
            (matches ("note\n" ^ group ^ "error: [More]\n"));
          assert_eq ~expected:false
            (matches ("Other.agda:1.2: error: [Other]\n" ^ group));
          assert_eq ~expected:false (matches "error: [One]\nerror: [Two]")
      | _ -> Test.fail "expected one rejection");
  it "should require the first proof error in the selected file" (fun () ->
      let matches output =
        Upstream_case.first_error ~source:"A.agda" ~output "One"
      in
      let line = "A.agda:1.2: error: [One]\n" in
      assert_eq ~expected:true (matches ("warning\n" ^ line));
      assert_eq ~expected:false (matches ("error: [Other]\n" ^ line));
      assert_eq ~expected:false (matches ("B.agda:4.5: error: [One]\n" ^ line));
      assert_eq ~expected:false (matches "A.agda:1.2: error: [Other]\n"));
  it "should require the complete sequence for unlocated groups" (fun () ->
      match rejected ~has_flags:no_flags "A.agda\tOne,Two@unlocated\tbad\n" with
      | Ok [ case ] ->
          let matches output =
            Upstream_case.matches_rejection ~source:"A.agda" ~output
              case.expected
          in
          let group = "error: [One]\nerror: [Two]\n" in
          assert_eq ~expected:true (matches group);
          assert_eq ~expected:false (matches "error: [Two]\nerror: [One]\n");
          assert_eq ~expected:false (matches (group ^ "error: [More]\n"))
      | _ -> Test.fail "expected one rejection")
