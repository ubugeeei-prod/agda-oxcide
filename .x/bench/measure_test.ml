open Test_support

let results = [| 3; 5; 7; 11 |]

let workload ?document_work name run : Workloads.workload =
  { name; run; results; document_work }

let failed fragment run =
  raises
    ~expected:("a failure mentioning " ^ fragment)
    ~matches:(function
      | Failure message -> Source_cases.contains message fragment | _ -> false)
    (fun () -> ignore (run ()))

let whole_cycles_and_a_prefix_determine_the_checksum () =
  let subject = workload "w" (fun _ -> 0) in
  Measure.check_checksum subject 0 0;
  Measure.check_checksum subject 1 3;
  Measure.check_checksum subject 3 15;
  Measure.check_checksum subject 4 26;
  (* Two whole cycles and the first three results. *)
  Measure.check_checksum subject 11 ((2 * 26) + 15)

let a_wrong_checksum_is_a_failure_that_names_both () =
  let subject = workload "scan" (fun _ -> 0) in
  failed "scan: expected checksum 26, got 25" (fun () ->
      Measure.check_checksum subject 4 25);
  failed "expected checksum 0, got 1" (fun () ->
      Measure.check_checksum subject 0 1)

let a_batch_is_timed_and_its_checksum_returned () =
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
  require (allocated >= 0.) "negative allocation"

let statistics scans parses checks : Workspace.statistics =
  { scans; parses; checks; proofs = 0 }

let document_work_is_the_difference_of_two_readings () =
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
    "a workload without a document reported work"

let recomputing_an_unchanged_document_is_a_failure () =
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
    [ statistics 1 0 0; statistics 0 1 0; statistics 0 0 1 ]

let () =
  describe "measure"
    [
      it "should ensure that whole cycles and a prefix determine the checksum"
        whole_cycles_and_a_prefix_determine_the_checksum;
      it "should ensure that a wrong checksum is a failure that names both"
        a_wrong_checksum_is_a_failure_that_names_both;
      it "should ensure that a batch is timed and its checksum returned"
        a_batch_is_timed_and_its_checksum_returned;
      it "should ensure that document work is the difference of two readings"
        document_work_is_the_difference_of_two_readings;
      it "should ensure that recomputing an unchanged document is a failure"
        recomputing_an_unchanged_document_is_a_failure;
    ]
