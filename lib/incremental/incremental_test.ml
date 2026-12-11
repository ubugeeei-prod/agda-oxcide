let describe, require, equal_int = Test.(describe, require, equal_int)
let same, raises, invalid_argument = Test.(same, raises, invalid_argument)
let fail = Test.fail

type pipeline = {
  engine : Incremental.engine;
  input : int Incremental.input;
  unused : int Incremental.input;
  parity : int Incremental.query;
  downstream : int Incremental.query;
}

let () =
  describe "incremental" @@ fun it ->
  let pipeline () =
    let engine = Incremental.create () in
    let input = Incremental.input engine ~equal:Int.equal 2 in
    let unused = Incremental.input engine ~equal:Int.equal 0 in
    let parity =
      Incremental.derive engine ~equal:Int.equal (fun reader ->
          Incremental.read reader (Incremental.source input) mod 2)
    in
    let downstream =
      Incremental.derive engine ~equal:Int.equal (fun reader ->
          10 + Incremental.read reader parity)
    in
    { engine; input; unused; parity; downstream }
  in

  let rejected message exercise =
    raises ~expected:message
      ~matches:(function
        | Invalid_argument found -> String.equal found message | _ -> false)
      exercise
  in

  let resource_exhausted expected exercise =
    raises ~expected:"the configured query resource limit"
      ~matches:(function
        | Incremental.Resource_exhausted actual -> actual = expected
        | _ -> false)
      exercise
  in
  it "should ensure that unrelated changes reuse cached results" (fun () ->
      let p = pipeline () in
      equal_int ~expected:10 (Incremental.get p.engine p.downstream);
      Incremental.set p.engine p.unused 1;
      equal_int ~expected:10 (Incremental.get p.engine p.downstream);
      equal_int ~expected:1 (Incremental.executions p.parity);
      equal_int ~expected:1 (Incremental.executions p.downstream));
  it "should ensure that equal results backdate and changed results propagate"
    (fun () ->
      let p = pipeline () in
      ignore (Incremental.get p.engine p.downstream);
      Incremental.set p.engine p.input 4;
      equal_int ~expected:10 (Incremental.get p.engine p.downstream);
      equal_int ~expected:2 (Incremental.executions p.parity);
      equal_int ~expected:1 (Incremental.executions p.downstream);
      Incremental.set p.engine p.input 5;
      equal_int ~expected:11 (Incremental.get p.engine p.downstream);
      equal_int ~expected:2 (Incremental.executions p.downstream);
      Incremental.set p.engine p.input 5;
      ignore (Incremental.get p.engine p.downstream);
      equal_int ~expected:3 (Incremental.executions p.parity));
  it "should rerun a dependent whose input changed and changed back" (fun () ->
      (* Conformance with `history-faithful` in incremental.agda: after
         several unread revisions the stamp has moved even though the value
         is the one seen, so the dependent runs again and stays correct. *)
      let engine = Incremental.create () in
      let input = Incremental.input engine ~equal:Int.equal 1 in
      let dependent =
        Incremental.derive engine ~equal:Int.equal (fun reader ->
            10 * Incremental.read reader (Incremental.source input))
      in
      equal_int ~expected:10 (Incremental.get engine dependent);
      List.iter (Incremental.set engine input) [ 2; 3; 1 ];
      equal_int ~expected:10 (Incremental.get engine dependent);
      equal_int ~expected:2 (Incremental.executions dependent);
      List.iter (Incremental.set engine input) [ 4; 5 ];
      equal_int ~expected:50 (Incremental.get engine dependent);
      equal_int ~expected:3 (Incremental.executions dependent));
  it "should ensure that equal results preserve the published object" (fun () ->
      let p = pipeline () in
      let query =
        Incremental.derive p.engine
          ~equal:(fun left right -> !left = !right)
          (fun reader ->
            ref (Incremental.read reader (Incremental.source p.input) mod 2))
      in
      let original = Incremental.get p.engine query in
      Incremental.set p.engine p.input 4;
      same original (Incremental.get p.engine query);
      equal_int ~expected:2 (Incremental.executions query));
  it "should ensure that branch changes replace obsolete dependencies"
    (fun () ->
      let p = pipeline () in
      let branch = Incremental.input p.engine ~equal:Bool.equal true in
      let conditional =
        Incremental.derive p.engine ~equal:Int.equal (fun reader ->
            if Incremental.read reader (Incremental.source branch) then
              Incremental.read reader (Incremental.source p.input)
            else Incremental.read reader (Incremental.source p.unused))
      in
      equal_int ~expected:2 (Incremental.get p.engine conditional);
      Incremental.set p.engine branch false;
      equal_int ~expected:0 (Incremental.get p.engine conditional);
      let calls = Incremental.executions conditional in
      Incremental.set p.engine p.input 8;
      equal_int ~expected:0 (Incremental.get p.engine conditional);
      equal_int ~expected:calls (Incremental.executions conditional));
  it "should ensure that readers expire after evaluation" (fun () ->
      let p = pipeline () in
      let saved = ref None in
      let query =
        Incremental.derive p.engine ~equal:Int.equal (fun reader ->
            saved := Some reader;
            Incremental.read reader (Incremental.source p.input))
      in
      ignore (Incremental.get p.engine query);
      match !saved with
      | Some reader ->
          (* It is refused as expired, not merely as some other evaluation's. *)
          rejected "Incremental.read: expired reader" (fun () ->
              ignore (Incremental.read reader p.parity))
      | None -> fail "the query did not save its reader");
  it "should ensure that computation failures do not poison the cache"
    (fun () ->
      let p = pipeline () in
      let query =
        Incremental.derive p.engine ~equal:Int.equal (fun reader ->
            let value = Incremental.read reader (Incremental.source p.input) in
            if value = 9 then failwith "expected query failure" else value)
      in
      equal_int ~expected:2 (Incremental.get p.engine query);
      Incremental.set p.engine p.input 9;
      raises ~expected:"the computation failure"
        ~matches:(function
          | Failure message -> message = "expected query failure" | _ -> false)
        (fun () -> ignore (Incremental.get p.engine query));
      Incremental.set p.engine p.input 10;
      equal_int ~expected:10 (Incremental.get p.engine query));
  it "should run a failed query again at the same revision" (fun () ->
      (* Conformance with `ensure-failed` and `verified-answered` in
         incremental.agda: a failure marks nothing verified, so a retry
         without any input change runs the computation again. The callback
         fails only on its first run to observe this. *)
      let p = pipeline () in
      let attempts = ref 0 in
      let query =
        Incremental.derive p.engine ~equal:Int.equal (fun reader ->
            incr attempts;
            let value = Incremental.read reader (Incremental.source p.input) in
            if !attempts = 1 then failwith "first attempt" else value)
      in
      raises ~expected:"the first failure"
        ~matches:(function
          | Failure message -> message = "first attempt" | _ -> false)
        (fun () -> ignore (Incremental.get p.engine query));
      equal_int ~expected:2 (Incremental.get p.engine query);
      equal_int ~expected:2 (Incremental.executions query);
      equal_int ~expected:2 (Incremental.get p.engine query);
      equal_int ~expected:2 (Incremental.executions query));
  it "should ensure that equality failures do not publish results" (fun () ->
      let p = pipeline () in
      let query =
        Incremental.derive p.engine
          ~equal:(fun previous value ->
            if value = 9 then failwith "expected equality failure";
            previous = value)
          (fun reader -> Incremental.read reader (Incremental.source p.input))
      in
      equal_int ~expected:2 (Incremental.get p.engine query);
      Incremental.set p.engine p.input 9;
      for _ = 1 to 2 do
        raises ~expected:"the equality failure"
          ~matches:(function
            | Failure message -> message = "expected equality failure"
            | _ -> false)
          (fun () -> ignore (Incremental.get p.engine query))
      done;
      equal_int ~expected:3 (Incremental.executions query);
      Incremental.set p.engine p.input 10;
      equal_int ~expected:10 (Incremental.get p.engine query));
  it "should ensure that cycles remain detectable after failure" (fun () ->
      let engine = Incremental.create () in
      let recursive = ref None in
      let query =
        Incremental.derive engine ~equal:Int.equal (fun reader ->
            match !recursive with
            | Some self -> Incremental.read reader self
            | None -> 0)
      in
      recursive := Some query;
      for _ = 1 to 2 do
        raises ~expected:"Cycle"
          ~matches:(function Incremental.Cycle _ -> true | _ -> false)
          (fun () -> ignore (Incremental.get engine query))
      done);
  it "should ensure that evaluation rejects mutation and hidden reads"
    (fun () ->
      let p = pipeline () in
      let mutating =
        Incremental.derive p.engine ~equal:Int.equal (fun _ ->
            Incremental.set p.engine p.input 0;
            0)
      in
      invalid_argument (fun () -> ignore (Incremental.get p.engine mutating));
      equal_int ~expected:2
        (Incremental.get p.engine (Incremental.source p.input));
      let hidden =
        Incremental.derive p.engine ~equal:Int.equal (fun _ ->
            Incremental.get p.engine p.parity)
      in
      invalid_argument (fun () -> ignore (Incremental.get p.engine hidden)));
  it "should ensure that cross-engine access cannot bypass readers" (fun () ->
      let p = pipeline () in
      let other = Incremental.create () in
      let input = Incremental.input other ~equal:Int.equal 42 in
      invalid_argument (fun () -> ignore (Incremental.get other p.parity));
      let hidden_read =
        Incremental.derive p.engine ~equal:Int.equal (fun _ ->
            Incremental.get other (Incremental.source input))
      in
      invalid_argument (fun () -> ignore (Incremental.get p.engine hidden_read));
      let hidden_write =
        Incremental.derive p.engine ~equal:Int.equal (fun _ ->
            Incremental.set other input 43;
            0)
      in
      invalid_argument (fun () ->
          ignore (Incremental.get p.engine hidden_write));
      (* Outside any evaluation, the engine check itself refuses the mix. *)
      rejected "Incremental: mixed engines" (fun () ->
          Incremental.set p.engine input 43);
      let mixed_read =
        Incremental.derive p.engine ~equal:Int.equal (fun reader ->
            Incremental.read reader (Incremental.source input))
      in
      rejected "Incremental: mixed engines" (fun () ->
          ignore (Incremental.get p.engine mixed_read));
      equal_int ~expected:42 (Incremental.get other (Incremental.source input)));
  it "should ensure that independent domains have independent guards" (fun () ->
      let engine = Incremental.create () in
      let query =
        Incremental.derive engine ~equal:Int.equal (fun _ ->
            (* One isolated domain tests guard ownership; this is not a production pool. *)
            let worker =
              (Domain.Safe.spawn [@alert "-do_not_spawn_domains"]) (fun () ->
                  let isolated = Incremental.create () in
                  let value = Incremental.input isolated ~equal:Int.equal 7 in
                  Incremental.get isolated (Incremental.source value))
            in
            Domain.join worker)
      in
      equal_int ~expected:7 (Incremental.get engine query));
  it "should ensure that incremental results agree with 1,001 fresh evaluations"
    (fun () ->
      let p = pipeline () in
      for value = 0 to 1000 do
        Incremental.set p.engine p.input value;
        equal_int
          ~expected:(10 + (value mod 2))
          (Incremental.get p.engine p.downstream)
      done);
  it "should ensure that work exhaustion allows later recomputation" (fun () ->
      let engine = Incremental.create ~max_steps:3 () in
      let input = Incremental.input engine ~equal:Int.equal 2 in
      let query =
        Incremental.derive engine ~equal:Int.equal (fun reader ->
            let repetitions =
              Incremental.read reader (Incremental.source input)
            in
            for _ = 1 to repetitions do
              ignore (Incremental.read reader (Incremental.source input))
            done;
            repetitions)
      in
      for _ = 1 to 2 do
        resource_exhausted Incremental.Work_steps (fun () ->
            ignore (Incremental.get engine query))
      done;
      Incremental.set engine input 0;
      equal_int ~expected:0 (Incremental.get engine query);
      equal_int ~expected:3 (Incremental.executions query);
      equal_int ~expected:0 (Incremental.get engine query));
  it "should ensure that depth exhaustion unwinds the active chain" (fun () ->
      let engine = Incremental.create ~max_depth:2 () in
      let branch = Incremental.input engine ~equal:Bool.equal true in
      let leaf = Incremental.derive engine ~equal:Int.equal (fun _ -> 7) in
      let middle =
        Incremental.derive engine ~equal:Int.equal (fun reader ->
            Incremental.read reader leaf)
      in
      let root =
        Incremental.derive engine ~equal:Int.equal (fun reader ->
            if Incremental.read reader (Incremental.source branch) then
              Incremental.read reader middle
            else 0)
      in
      for _ = 1 to 2 do
        resource_exhausted Incremental.Dependency_depth (fun () ->
            ignore (Incremental.get engine root))
      done;
      Incremental.set engine branch false;
      equal_int ~expected:0 (Incremental.get engine root);
      equal_int ~expected:7 (Incremental.get engine middle));
  it "should ensure that zero and negative query limits are explicit" (fun () ->
      let no_work = Incremental.create ~max_steps:0 () in
      let input = Incremental.input no_work ~equal:Int.equal 42 in
      resource_exhausted Incremental.Work_steps (fun () ->
          ignore (Incremental.get no_work (Incremental.source input)));
      let no_depth = Incremental.create ~max_steps:1 ~max_depth:0 () in
      let input = Incremental.input no_depth ~equal:Int.equal 42 in
      equal_int ~expected:42
        (Incremental.get no_depth (Incremental.source input));
      let query = Incremental.derive no_depth ~equal:Int.equal (fun _ -> 0) in
      resource_exhausted Incremental.Dependency_depth (fun () ->
          ignore (Incremental.get no_depth query));
      invalid_argument (fun () ->
          ignore (Incremental.create ~max_steps:(-1) ()));
      invalid_argument (fun () ->
          ignore (Incremental.create ~max_depth:(-1) ())));
  (* The documented default depth is 256: the default engine accepts exactly the
   chains of fresh queries that an engine created with 256 accepts. *)
  it "should ensure that the default depth is 256" (fun () ->
      let deepest create =
        let fits length =
          let engine = create () in
          let input = Incremental.input engine ~equal:Int.equal 0 in
          let previous = ref (Incremental.source input) in
          for _ = 1 to length do
            let dependency = !previous in
            previous :=
              Incremental.derive engine ~equal:Int.equal (fun reader ->
                  Incremental.read reader dependency)
          done;
          match Incremental.get engine !previous with
          | _ -> true
          | exception
              Incremental.Resource_exhausted Incremental.Dependency_depth ->
              false
        in
        let rec search length =
          if fits (length + 1) then search (length + 1) else length
        in
        search 0
      in
      let explicit = deepest (fun () -> Incremental.create ~max_depth:256 ()) in
      require (explicit < 300) "a depth of 256 did not bound the chain";
      equal_int ~expected:explicit (deepest (fun () -> Incremental.create ())));
  it "should ensure that default depth bounds 5,000 cached dependencies"
    (fun () ->
      let engine = Incremental.create () in
      let input = Incremental.input engine ~equal:Int.equal 0 in
      let previous = ref (Incremental.source input) in
      for _ = 1 to 5000 do
        let dependency = !previous in
        let query =
          Incremental.derive engine ~equal:Int.equal (fun reader ->
              Incremental.read reader dependency)
        in
        equal_int ~expected:0 (Incremental.get engine query);
        previous := query
      done;
      Incremental.set engine input 1;
      for _ = 1 to 2 do
        resource_exhausted Incremental.Dependency_depth (fun () ->
            ignore (Incremental.get engine !previous))
      done;
      equal_int ~expected:1 (Incremental.get engine (Incremental.source input)));
  it "should ensure that a saturated dependency memo retains every read"
    (fun () ->
      let engine = Incremental.create () in
      let inputs =
        Array.init 80 (fun index ->
            Incremental.input engine ~equal:Int.equal (index + 1))
      in
      let query =
        Incremental.derive engine ~equal:Int.equal (fun reader ->
            let total = ref 0 in
            Array.iter
              (fun input ->
                total :=
                  !total + Incremental.read reader (Incremental.source input))
              inputs;
            !total + Incremental.read reader (Incremental.source inputs.(64)))
      in
      equal_int ~expected:(3240 + 65) (Incremental.get engine query);
      Incremental.set engine inputs.(64) 999;
      equal_int ~expected:(3240 - 65 + 999 + 999) (Incremental.get engine query);
      Incremental.set engine inputs.(0) 0;
      equal_int
        ~expected:(3240 - 65 + 999 + 999 - 1)
        (Incremental.get engine query))
