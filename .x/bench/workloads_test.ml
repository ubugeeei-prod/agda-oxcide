open Test_support

let find name =
  match
    List.find_opt
      (fun (workload : Workloads.workload) -> workload.name = name)
      (Workloads.workloads ())
  with
  | Some workload -> workload
  | None -> failf "no workload named %s" name

(* The checksum of the first [count] operations, from the expected results. *)
let expected (workload : Workloads.workload) count =
  let sum = ref 0 in
  for index = 0 to count - 1 do
    sum := !sum + workload.results.(index mod Workloads.variants)
  done;
  !sum

let agrees name =
  let workload = find name in
  List.iter
    (fun count ->
      equal_int ~expected:(expected workload count) (workload.run count))
    [ 0; 1; 3; Workloads.variants; (2 * Workloads.variants) + 1 ]

let a_checksum_is_the_sum_of_the_inputs'_results () =
  let calls = ref 0 in
  let operation value =
    incr calls;
    value
  in
  equal_int
    ~expected:(10 + 20 + 30 + 40 + 10 + 20)
    (Workloads.repeat operation [| 10; 20; 30; 40 |] 6);
  equal_int ~expected:6 !calls;
  equal_int ~expected:0 (Workloads.repeat operation [| 10; 20; 30; 40 |] 0)

let scans_find_the_needle_where_it_was_placed () =
  (* Early: just after the start. Late: just before the end. Miss: nowhere,
     so the scan reports the length. *)
  require ((find "scan_scalar_early").results = [| 1; 2; 3; 4 |]) "early";
  require
    ((find "scan_scalar_late").results = [| 1023; 1022; 1021; 1020 |])
    "late";
  require
    ((find "scan_scalar_miss").results = [| 1024; 1024; 1024; 1024 |])
    "miss";
  List.iter agrees
    [
      "scan_scalar_early";
      "scan_scalar_late";
      "scan_scalar_miss";
      "scan_swar_early";
      "scan_swar_late";
      "scan_swar_miss";
    ]

let both_scanners_have_the_same_expectations () =
  List.iter
    (fun scenario ->
      require
        ((find ("scan_scalar_" ^ scenario)).results
       = (find ("scan_swar_" ^ scenario)).results)
        scenario)
    [ "early"; "late"; "miss" ]

let slices_match_on_alternate_inputs () =
  require ((find "source_equal").results = [| 1; 0; 1; 0 |]) "the pattern";
  agrees "source_equal";
  agrees "source_copy"

let checking_counts_the_declarations_of_each_source () =
  require ((find "check_fresh").results = [| 1; 2; 3; 4 |]) "the counts";
  List.iter agrees
    [ "check_fresh"; "check_cached"; "check_noop_update"; "check_changed" ]

let names_are_unique_and_only_documents_report_work () =
  let all = Workloads.workloads () in
  let names =
    List.map (fun (workload : Workloads.workload) -> workload.name) all
  in
  equal_int ~expected:12 (List.length names);
  equal_int ~expected:12 (List.length (List.sort_uniq String.compare names));
  List.iter
    (fun (workload : Workloads.workload) ->
      equal_int ~expected:Workloads.variants (Array.length workload.results);
      require (workload.document_work = None) workload.name)
    all

let a_failed_check_names_its_position () =
  raises ~expected:"a failure with a position"
    ~matches:(function
      | Failure message -> String.starts_with ~prefix:"fixture at 2:5" message
      | _ -> false)
    (fun () ->
      ignore
        (Workloads.checked (Check.run (Source.of_string "x : Set\nx = Set\n"))))

let () =
  describe "workloads"
    [
      it "should ensure that a checksum is the sum of the inputs' results"
        a_checksum_is_the_sum_of_the_inputs'_results;
      it "should ensure that scans find the needle where it was placed"
        scans_find_the_needle_where_it_was_placed;
      it "should ensure that both scanners have the same expectations"
        both_scanners_have_the_same_expectations;
      it "should ensure that slices match on alternate inputs"
        slices_match_on_alternate_inputs;
      it "should ensure that checking counts the declarations of each source"
        checking_counts_the_declarations_of_each_source;
      it "should ensure that names are unique and only documents report work"
        names_are_unique_and_only_documents_report_work;
      it "should ensure that a failed check names its position"
        a_failed_check_names_its_position;
    ]
