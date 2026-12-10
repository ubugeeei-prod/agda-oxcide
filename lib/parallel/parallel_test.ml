open Test_support

let results_keep_the_order_of_the_items () =
  let items = List.init 1000 Fun.id in
  require
    (Parallel.map (fun n -> n * n) items = List.map (fun n -> n * n) items)
    "integers came back in another order";
  let words = List.init 300 (fun index -> String.make (index mod 7) 'a') in
  require
    (Parallel.map String.length words = List.map String.length words)
    "strings came back in another order";
  require (Parallel.map (fun n -> n + 1) [] = []) "the empty list";
  require (Parallel.map (fun n -> n + 1) [ 41 ] = [ 42 ]) "one item"

let every_item_is_processed_exactly_once () =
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
  equal_int ~expected:(499 * 500 / 2) sum

(* Enough work per item that a second domain has started before the first
   has taken everything. *)
let busy n =
  let total = ref 0 in
  for step = 1 to 200_000 do
    total := (!total + (step * n)) land 0xffff
  done;
  !total

let several_domains_share_the_work () =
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
    require (List.length domains >= 2) "one domain did all the work"

let one_worker_stays_on_the_calling_domain () =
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
    "one worker left the calling domain"

let a_failure_is_raised_after_every_item_ran () =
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
  equal_int ~expected:100 (Atomic.get calls)

let the_number_of_workers_is_validated () =
  invalid_argument (fun () ->
      ignore (Parallel.map ~max_workers:0 (fun n -> n) [ 1; 2 ]));
  invalid_argument (fun () ->
      ignore (Parallel.map ~max_workers:(-1) (fun n -> n) [ 1; 2 ]));
  require (Parallel.available () >= 1) "no domain is available";
  (* More workers than items is not an error. *)
  require
    (Parallel.map ~max_workers:64 (fun n -> n) [ 1; 2 ] = [ 1; 2 ])
    "two items"

let () =
  describe "parallel"
    [
      it "should ensure that results keep the order of the items"
        results_keep_the_order_of_the_items;
      it "should ensure that every item is processed exactly once"
        every_item_is_processed_exactly_once;
      it "should ensure that several domains share the work"
        several_domains_share_the_work;
      it "should ensure that one worker stays on the calling domain"
        one_worker_stays_on_the_calling_domain;
      it "should ensure that a failure is raised after every item ran"
        a_failure_is_raised_after_every_item_ran;
      it "should ensure that the number of workers is validated"
        the_number_of_workers_is_validated;
    ]
