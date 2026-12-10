open Test_support

let every_pattern_installs_the_expected_scoped_solution () =
  List.iter
    (fun width ->
      let workload = Solve.pattern width in
      equal_int ~expected:3 (workload.run 3);
      let permuted = Solve.pattern ~permuted:true width in
      expect (permuted.run 3) |> to_equal 3)
    [ 1; 2; 8; 32; 128; 512 ]

let the_source_fixture_solves_a_real_implicit_argument () =
  match Check.run (Source.of_string (Solve.source ())) with
  | Ok result -> equal_int ~expected:2 (Check.declarations result)
  | Error error -> fail error.message

let all_workloads_validate_their_outcomes () =
  let workloads = Solve.workloads () in
  equal_int ~expected:9 (List.length workloads);
  List.iter
    (fun (workload : Workloads.workload) ->
      equal_int ~expected:(2 * workload.results.(0)) (workload.run 2))
    workloads

let () =
  describe "solve"
    [
      it "should ensure that patterns install the complete scoped solution"
        every_pattern_installs_the_expected_scoped_solution;
      it "should ensure that the source fixture solves an implicit argument"
        the_source_fixture_solves_a_real_implicit_argument;
      it "should ensure that every benchmark validates its result"
        all_workloads_validate_their_outcomes;
    ]
