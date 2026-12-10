type 'a measurement = {
  result : 'a;
  wall_ns : int64;
  cpu_ns : float;
  allocated_bytes : float;
}

let measure ~iterations (run @ local) =
  let now_ns () =
    Runtime_events.Timestamp.get_current () |> Runtime_events.Timestamp.to_int64
  in
  let cpu_start = Sys.time () in
  let wall_start = now_ns () in
  let before = Gc.allocated_bytes () in
  let result = run iterations in
  let allocated_bytes = Gc.allocated_bytes () -. before in
  let wall_ns = Int64.sub (now_ns ()) wall_start in
  let cpu_ns = (Sys.time () -. cpu_start) *. 1e9 in
  { result; wall_ns; cpu_ns; allocated_bytes }

let check_checksum ~name ~iterations ~results actual =
  let variants = Array.length results in
  if variants = 0 || iterations < 0 then invalid_arg "Bench.check_checksum";
  let cycle = Array.fold_left ( + ) 0 results in
  let expected = ref (iterations / variants * cycle) in
  for index = 0 to (iterations mod variants) - 1 do
    expected := !expected + results.(index)
  done;
  if actual <> !expected then
    failwith
      (Printf.sprintf "%s: expected checksum %d, got %d" name !expected actual)

type heap = Minor | Major

let sample_allocations ~sampling_rate ~iterations (run @ local) =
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
  let active = Gc.Memprof.start ~sampling_rate ~callstack_size:16 tracker in
  let result =
    match
      let result = run iterations in
      (* Give deferred allocation callbacks a collection before stopping. *)
      Gc.minor ();
      result
    with
    | result ->
        finish active;
        result
    | exception exn ->
        let backtrace = Printexc.get_raw_backtrace () in
        finish active;
        Printexc.raise_with_backtrace exn backtrace
  in
  let stacks =
    Hashtbl.to_seq sites |> List.of_seq
    |> List.sort (fun (_, left) (_, right) -> Int.compare right left)
  in
  (result, stacks)
