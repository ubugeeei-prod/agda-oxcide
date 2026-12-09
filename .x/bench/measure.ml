(* Run workloads: verify checksums, time batches, count document work, and
   sample allocations. *)

open Workloads

let check_checksum workload iterations actual =
  let cycle = Array.fold_left ( + ) 0 workload.results in
  let expected = ref (iterations / variants * cycle) in
  for index = 0 to (iterations mod variants) - 1 do
    expected := !expected + workload.results.(index)
  done;
  if actual <> !expected then
    failwith
      (Printf.sprintf "%s: expected checksum %d, got %d" workload.name !expected
         actual)

let now_ns () =
  Runtime_events.Timestamp.get_current () |> Runtime_events.Timestamp.to_int64

let read_work workload run =
  match workload.document_work with
  | None -> (run (), None)
  | Some work ->
      let before = work.statistics () in
      let result = run () in
      let after = work.statistics () in
      let scans = after.scans - before.scans in
      let parses = after.parses - before.parses in
      let checks = after.checks - before.checks in
      if work.expect_reuse && (scans <> 0 || parses <> 0 || checks <> 0) then
        failwith (workload.name ^ ": recomputed an unchanged document");
      (result, Some (scans, parses, checks))

let timed iterations workload () =
  let cpu_start = Sys.time () in
  let wall_start = now_ns () in
  let before = Gc.allocated_bytes () in
  let checksum = workload.run iterations in
  let allocated = Gc.allocated_bytes () -. before in
  let wall_ns = Int64.sub (now_ns ()) wall_start in
  let cpu_ns = (Sys.time () -. cpu_start) *. 1e9 in
  (checksum, wall_ns, cpu_ns, allocated)

let measure ~report_work iterations sample workload =
  let (checksum, wall_ns, cpu_ns, allocated), counters =
    read_work workload (timed iterations workload)
  in
  check_checksum workload iterations checksum;
  Printf.printf "%s,%d,%d,%Ld,%.0f,%.0f,%.6f,%d" workload.name sample iterations
    wall_ns cpu_ns allocated
    (allocated /. float_of_int iterations)
    checksum;
  (if report_work then
     match counters with
     | None -> print_string ",,,"
     | Some (scans, parses, checks) ->
         Printf.printf ",%d,%d,%d" scans parses checks);
  print_newline ()

let benchmark ~report_work ~iterations ~warmup ~runs selected =
  List.iter
    (fun workload ->
      for _ = 1 to warmup do
        check_checksum workload iterations (workload.run iterations)
      done)
    selected;
  Printf.printf
    "workload,sample,iterations,wall_ns,cpu_ns,allocated_bytes,bytes_per_op,checksum%s\n"
    (if report_work then ",scans,parses,checks" else "");
  for sample = 1 to runs do
    List.iter (measure ~report_work iterations sample) selected
  done

type heap = Minor | Major

let profile ~iterations ~sampling_rate workload =
  check_checksum workload iterations (workload.run iterations);
  Gc.full_major ();
  let sites = Hashtbl.create 16 in
  let record heap allocation =
    let key = (heap, allocation.Gc.Memprof.callstack) in
    let previous = Hashtbl.find_opt sites key |> Option.value ~default:0 in
    Hashtbl.replace sites key (previous + allocation.n_samples);
    None
  in
  let tracker =
    {
      Gc.Memprof.null_tracker with
      alloc_minor = record Minor;
      alloc_major = record Major;
    }
  in
  let finish active =
    Gc.Memprof.stop ();
    Gc.Memprof.discard active
  in
  let run () =
    let checksum = workload.run iterations in
    (* Give deferred allocation callbacks a collection before stopping. *)
    Gc.minor ();
    checksum
  in
  let active = Gc.Memprof.start ~sampling_rate ~callstack_size:16 tracker in
  let checksum =
    match run () with
    | checksum ->
        finish active;
        checksum
    | exception exn ->
        let backtrace = Printexc.get_raw_backtrace () in
        finish active;
        Printexc.raise_with_backtrace exn backtrace
  in
  check_checksum workload iterations checksum;
  let stacks =
    Hashtbl.to_seq sites |> List.of_seq
    |> List.sort (fun (_, left) (_, right) -> Int.compare right left)
  in
  let total =
    List.fold_left (fun total (_, samples) -> total + samples) 0 stacks
  in
  Printf.printf
    "profile: workload=%s iterations=%d sampling_rate=%g checksum=%d \
     word_samples=%d\n"
    workload.name iterations sampling_rate checksum total;
  List.iter
    (fun ((heap, stack), samples) ->
      let heap = match heap with Minor -> "minor" | Major -> "major" in
      let frames = Printexc.raw_backtrace_to_string stack in
      Printf.printf "heap=%s word_samples=%d\n%s" heap samples
        (if frames = "" then "  <no debug frames>\n" else frames))
    stacks
