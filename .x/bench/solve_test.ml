let describe, expect, to_equal = Test.(describe, expect, to_equal)
let equal_int, fail = Test.(equal_int, fail)

let () =
  describe "solve" @@ fun it ->
  it "should ensure that patterns install the complete scoped solution"
    (fun () ->
      List.iter
        (fun width ->
          let workload = Solve.pattern width in
          equal_int ~expected:3 (workload.run 3);
          let permuted = Solve.pattern ~permuted:true width in
          expect (permuted.run 3) |> to_equal 3)
        [ 1; 2; 8; 32; 128; 512 ]);
  it "should ensure that the source fixture solves an implicit argument"
    (fun () ->
      match Check.run (Source.of_string (Solve.source ())) with
      | Ok result -> equal_int ~expected:2 (Check.declarations result)
      | Error error -> fail error.message);
  it "should ensure that every benchmark validates its result" (fun () ->
      let workloads = Solve.workloads () in
      equal_int ~expected:9 (List.length workloads);
      List.iter
        (fun (workload : Workloads.workload) ->
          equal_int ~expected:(2 * workload.results.(0)) (workload.run 2))
        workloads)
