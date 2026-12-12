let describe, assert_eq = Test.(describe, assert_eq)

let () =
  describe "jit" @@ fun it ->
  let corpus = lazy (Scalar_programs_test.generate ()) in
  it "should agree with every natural evaluator witness" (fun () ->
      let checked, cases, _ = Lazy.force corpus in
      assert_eq ~expected:10080 (List.length cases);
      List.iter
        (fun (case : Scalar_programs_test.case) ->
          assert_eq ~expected:(Ok (Jit.Nat case.expected))
            (Jit.run checked ~entry:case.entry))
        cases);
  it "should agree with every Boolean evaluator witness" (fun () ->
      let checked, _, cases = Lazy.force corpus in
      assert_eq ~expected:3250 (List.length cases);
      List.iter
        (fun (case : Scalar_programs_test.case) ->
          assert_eq
            ~expected:(Ok (Jit.Bool (case.expected = 1)))
            (Jit.run checked ~entry:case.entry))
        cases)
