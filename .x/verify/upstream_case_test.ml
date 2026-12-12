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
          assert_eq ~expected:"missing name" first.expected.agx_reason;
          assert_eq ~expected:[ "Summary" ] first.expected.agda.unlocated;
          assert_eq ~expected:(Some "Scope.Error") first.expected.agda.located;
          assert_eq ~expected:[ "First"; "Last" ] second.expected.agda.unlocated;
          assert_eq ~expected:None second.expected.agda.located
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
        [ "Succeed/A.agda"; "X.agda,Y.agda,X.agda" ])
