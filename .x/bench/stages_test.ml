let describe, require, equal_int = Test.(describe, require, equal_int)
let failf = Test.failf

let () =
  describe "stages" @@ fun it ->
  let find name =
    match
      List.find_opt
        (fun (workload : Workloads.workload) -> workload.name = name)
        (Stages.agda_workloads ())
    with
    | Some workload -> workload
    | None -> failf "no stage named %s" name
  in

  let lines text = List.length (String.split_on_char '\n' text) - 1 in

  let every_stage_reports_the_fixture's_size () =
    List.iter
      (fun name ->
        let workload = find name in
        require
          (workload.results
          = Array.make Workloads.variants Stages.fixture_declarations)
          name;
        equal_int ~expected:(2 * Stages.fixture_declarations) (workload.run 2))
      [
        "agda_parse";
        "agda_typing";
        "agda_check";
        "agda_warm";
        "agda_noop";
        "agda_edit";
      ];
    let lex = find "agda_lex" in
    require (lex.results.(0) > Stages.fixture_declarations) "too few tokens";
    equal_int ~expected:lex.results.(0) (lex.run 1)
  in

  let work_of workload run =
    match (workload : Workloads.workload).document_work with
    | None -> failf "%s does not report document work" workload.name
    | Some work ->
        let before = work.statistics () in
        ignore (run ());
        let after = work.statistics () in
        ( work.expect_reuse,
          after.scans - before.scans,
          after.parses - before.parses,
          after.checks - before.checks )
  in
  it "should ensure that the fixture is a chain of definitions" (fun () ->
      let fixture = Stages.agda_fixture ~edited:false in
      (* A header of six lines, then a signature, a clause, and a blank line for
     each definition. *)
      equal_int
        ~expected:(6 + (3 * Stages.fixture_declarations))
        (lines fixture);
      require
        (Source_cases.contains fixture "id127 A value = id126 A value\n")
        "the last definition does not call its predecessor";
      match Check.run (Source.of_string fixture) with
      | Ok checked ->
          equal_int ~expected:Stages.fixture_declarations
            (Check.declarations checked)
      | Error diagnostic ->
          failf "the fixture is rejected: %s" diagnostic.message);
  it "should ensure that the edit changes one definition and still checks"
    (fun () ->
      let original = Stages.agda_fixture ~edited:false in
      let edited = Stages.agda_fixture ~edited:true in
      equal_int ~expected:(String.length original) (String.length edited);
      let differing = ref 0 in
      String.iteri
        (fun index character ->
          if character <> edited.[index] then incr differing)
        original;
      (* Only the callee of the last definition changes: 126 becomes 000. *)
      equal_int ~expected:3 !differing;
      require
        (Source_cases.contains edited "id127 A value = id000 A value\n")
        "the edit is not where it was expected";
      require
        (Result.is_ok (Check.run (Source.of_string edited)))
        "the edit is rejected");
  it "should ensure that every stage reports the fixture's size"
    every_stage_reports_the_fixture's_size;
  it "should ensure that an unchanged document is not checked again" (fun () ->
      List.iter
        (fun name ->
          let workload = find name in
          let reuse, scans, parses, checks =
            work_of workload (fun () -> workload.run 3)
          in
          require reuse (name ^ " does not expect reuse");
          equal_int ~expected:0 scans;
          equal_int ~expected:0 parses;
          equal_int ~expected:0 checks)
        [ "agda_warm"; "agda_noop" ]);
  it "should ensure that an edited document is checked once per edit" (fun () ->
      let workload = find "agda_edit" in
      let reuse, _, _, checks = work_of workload (fun () -> workload.run 3) in
      require (not reuse) "an edit expects reuse";
      equal_int ~expected:3 checks);
  it "should ensure that stages without a document report no work" (fun () ->
      List.iter
        (fun name -> require ((find name).document_work = None) name)
        [ "agda_lex"; "agda_parse"; "agda_typing"; "agda_check" ];
      equal_int ~expected:7 (List.length (Stages.agda_workloads ())))
