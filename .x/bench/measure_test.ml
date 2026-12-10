let describe, require, equal_int = Test.(describe, require, equal_int)
let equal_string, raises = Test.(equal_string, raises)

let () =
  describe "measure" @@ fun it ->
  let results = [| 3; 5; 7; 11 |] in

  let workload ?document_work name run : Workloads.workload =
    { name; run; results; document_work }
  in

  let failed fragment run =
    raises
      ~expected:("a failure mentioning " ^ fragment)
      ~matches:(function
        | Failure message -> Source_cases.contains message fragment | _ -> false)
      (fun () -> ignore (run ()))
  in

  let statistics scans parses checks : Workspace.statistics =
    { scans; parses; checks; proofs = 0 }
  in
  it "should ensure that whole cycles and a prefix determine the checksum"
    (fun () ->
      let subject = workload "w" (fun _ -> 0) in
      Measure.check_checksum subject 0 0;
      Measure.check_checksum subject 1 3;
      Measure.check_checksum subject 3 15;
      Measure.check_checksum subject 4 26;
      (* Two whole cycles and the first three results. *)
      Measure.check_checksum subject 11 ((2 * 26) + 15));
  it "should ensure that a wrong checksum is a failure that names both"
    (fun () ->
      let subject = workload "scan" (fun _ -> 0) in
      failed "scan: expected checksum 26, got 25" (fun () ->
          Measure.check_checksum subject 4 25);
      failed "expected checksum 0, got 1" (fun () ->
          Measure.check_checksum subject 0 1));
  it "should ensure that a batch is timed and its checksum returned" (fun () ->
      let calls = ref [] in
      let subject =
        workload "w" (fun iterations ->
            calls := iterations :: !calls;
            iterations * 2)
      in
      let checksum, wall_ns, cpu_ns, allocated = Measure.timed 21 subject () in
      equal_int ~expected:42 checksum;
      require (!calls = [ 21 ]) "the workload did not run exactly once";
      require (wall_ns >= 0L) "negative wall time";
      require (cpu_ns >= 0.) "negative CPU time";
      require (allocated >= 0.) "negative allocation");
  it "should ensure that document work is the difference of two readings"
    (fun () ->
      let reading = ref (statistics 10 20 30) in
      let document_work : Workloads.document_work =
        { statistics = (fun () -> !reading); expect_reuse = false }
      in
      let subject = workload ~document_work "w" (fun _ -> 0) in
      let result, counters =
        Measure.read_work subject (fun () ->
            reading := statistics 11 23 36;
            "ran")
      in
      equal_string ~expected:"ran" result;
      require (counters = Some (1, 3, 6)) "the differences";
      let plain = workload "w" (fun _ -> 0) in
      require
        (snd (Measure.read_work plain (fun () -> ())) = None)
        "a workload without a document reported work");
  it "should ensure that recomputing an unchanged document is a failure"
    (fun () ->
      let reading = ref (statistics 0 0 0) in
      let document_work : Workloads.document_work =
        { statistics = (fun () -> !reading); expect_reuse = true }
      in
      let subject = workload ~document_work "agda_warm" (fun _ -> 0) in
      require
        (snd (Measure.read_work subject (fun () -> ())) = Some (0, 0, 0))
        "an untouched document";
      List.iter
        (fun after ->
          reading := statistics 0 0 0;
          failed "agda_warm: recomputed an unchanged document" (fun () ->
              Measure.read_work subject (fun () -> reading := after)))
        [ statistics 1 0 0; statistics 0 1 0; statistics 0 0 1 ])
