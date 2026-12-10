let describe, require, equal_int = Test.(describe, require, equal_int)
let raises, invalid_argument = Test.(raises, invalid_argument)

let () =
  describe "parallel" @@ fun it ->
  let busy n =
    let total = ref 0 in
    for step = 1 to 200_000 do
      total := (!total + (step * n)) land 0xffff
    done;
    !total
  in
  it "should ensure that results keep the order of the items" (fun () ->
      let items = List.init 1000 Fun.id in
      require
        (Parallel.map (fun n -> n * n) items = List.map (fun n -> n * n) items)
        "integers came back in another order";
      let words = List.init 300 (fun index -> String.make (index mod 7) 'a') in
      require
        (Parallel.map String.length words = List.map String.length words)
        "strings came back in another order";
      require (Parallel.map (fun n -> n + 1) [] = []) "the empty list";
      require (Parallel.map (fun n -> n + 1) [ 41 ] = [ 42 ]) "one item");
  it "should ensure that every item is processed exactly once" (fun () ->
      let calls = Atomic.make 0 in
      let items = List.init 500 Fun.id in
      let sum =
        List.fold_left ( + ) 0
          (Parallel.map
             (fun n ->
               Atomic.incr calls;
               n)
             items)
      in
      equal_int ~expected:500 (Atomic.get calls);
      equal_int ~expected:(499 * 500 / 2) sum);
  it "should process every item in the final partial batch" (fun () ->
      let items = List.init 515 Fun.id in
      let square n = n * n in
      require
        (Parallel.map ~max_workers:2 square items = List.map square items)
        "the final partial batch changed the ordered output");
  it "should ensure that several domains share the work" (fun () ->
      let items = List.init 200 Fun.id in
      let domains =
        Parallel.map
          (fun n ->
            ignore (busy n);
            Multicore.current_domain ())
          items
        |> List.sort_uniq Int.compare
      in
      require (domains <> []) "nothing ran";
      if Parallel.available () >= 2 then
        require (List.length domains >= 2) "one domain did all the work");
  it "should ensure that one worker stays on the calling domain" (fun () ->
      let here = Multicore.current_domain () in
      let domains =
        Parallel.map ~max_workers:1
          (fun n ->
            ignore (busy n);
            Multicore.current_domain ())
          (List.init 20 Fun.id)
      in
      require
        (List.for_all (fun domain -> domain = here) domains)
        "one worker left the calling domain");
  it "should ensure that a failure is raised after every item ran" (fun () ->
      let calls = Atomic.make 0 in
      let items = List.init 100 Fun.id in
      raises ~expected:"the first failure in list order"
        ~matches:(function
          | Parallel.Worker_failed message -> message = {|Failure("item 30")|}
          | _ -> false)
        (fun () ->
          ignore
            (Parallel.map
               (fun n ->
                 Atomic.incr calls;
                 if n = 30 || n = 70 then failwith (Printf.sprintf "item %d" n);
                 n)
               items));
      equal_int ~expected:100 (Atomic.get calls);
      (* One worker fails the same way, also only after every item ran. *)
      let calls = Atomic.make 0 in
      raises ~expected:"the same failure with one worker"
        ~matches:(function
          | Parallel.Worker_failed message -> message = {|Failure("item 30")|}
          | _ -> false)
        (fun () ->
          ignore
            (Parallel.map ~max_workers:1
               (fun n ->
                 Atomic.incr calls;
                 if n = 30 || n = 70 then failwith (Printf.sprintf "item %d" n);
                 n)
               items));
      equal_int ~expected:100 (Atomic.get calls));
  it "should give every worker a state that no other worker touches" (fun () ->
      (* A state counts the items its worker has taken. If two domains shared
         one, the counts seen on some domain would skip or repeat a number. *)
      let items = List.init 400 Fun.id in
      let seen =
        Parallel.map_with
          ~init:(fun () -> ref 0)
          (fun count n : (int * int) ->
            ignore (busy n);
            incr count;
            ((Multicore.current_domain () :> int), !count))
          items
      in
      equal_int ~expected:400 (List.length seen);
      let domains = List.sort_uniq Int.compare (List.map fst seen) in
      List.iter
        (fun domain ->
          let counts =
            List.filter_map
              (fun (other, count) ->
                if other = domain then Some count else None)
              seen
            |> List.sort Int.compare
          in
          require
            (counts = List.init (List.length counts) (fun index -> index + 1))
            "a state was shared between domains")
        domains;
      if Parallel.available () >= 2 then
        require (List.length domains >= 2) "one domain did all the work");
  it "should keep one state when there is one worker" (fun () ->
      require
        (Parallel.map_with ~max_workers:1
           ~init:(fun () -> ref 0)
           (fun count n ->
             count := !count + n;
             !count)
           [ 1; 2; 3; 4 ]
        = [ 1; 3; 6; 10 ])
        "the items of one worker did not share its state";
      require
        (Parallel.map_with ~init:(fun () -> ref 0) (fun _ n -> n) [] = [])
        "the empty list");
  it "should fail the items of a worker whose state cannot be made" (fun () ->
      let calls = Atomic.make 0 in
      List.iter
        (fun max_workers ->
          raises ~expected:"the failure of the state"
            ~matches:(function
              | Parallel.Worker_failed message ->
                  message = {|Failure("no state")|}
              | _ -> false)
            (fun () ->
              ignore
                (Parallel.map_with ~max_workers
                   ~init:(fun () -> failwith "no state")
                   (fun () n ->
                     Atomic.incr calls;
                     n)
                   (List.init 50 Fun.id))))
        [ 1; 4 ];
      equal_int ~expected:0 (Atomic.get calls));
  it "should ensure that the number of workers is validated" (fun () ->
      invalid_argument (fun () ->
          ignore
            (Parallel.map_with ~max_workers:0
               ~init:(fun () -> ())
               (fun () n -> n)
               [ 1; 2 ]));
      invalid_argument (fun () ->
          ignore (Parallel.map ~max_workers:0 (fun n -> n) [ 1; 2 ]));
      invalid_argument (fun () ->
          ignore (Parallel.map ~max_workers:(-1) (fun n -> n) [ 1; 2 ]));
      require (Parallel.available () >= 1) "no domain is available";
      (* More workers than items is not an error. *)
      require
        (Parallel.map ~max_workers:64 (fun n -> n) [ 1; 2 ] = [ 1; 2 ])
        "two items")
