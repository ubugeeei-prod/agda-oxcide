exception Worker_failed of string

let available () = Multicore.max_domains ()

(* The queue and the results are immutable lists in atomic cells. Taking and
   adding retry on interference, so no lock is held while an item is
   processed. *)
let rec take queue =
  match Atomic.get queue with
  | [] -> None
  | item :: rest as seen ->
      if Atomic.compare_and_set queue seen rest then Some item else take queue

let rec add results item =
  let seen = Atomic.get results in
  if not (Atomic.compare_and_set results seen (item :: seen)) then
    add results item

let map (type (a : immutable_data) (b : immutable_data)) ?max_workers
    (f : (a -> b) @ portable) (items : a list) : b list =
  let limit =
    match max_workers with
    | None -> available ()
    | Some limit ->
        if limit <= 0 then invalid_arg "Parallel.map: max_workers";
        limit
  in
  let count = List.length items in
  let workers = min count limit in
  let outcome item =
    match f item with
    | value -> Ok value
    | exception exn -> Error (Printexc.to_string exn)
  in
  let values outcomes =
    List.map
      (function
        | Ok value -> value | Error message -> raise (Worker_failed message))
      outcomes
  in
  (* One worker behaves like several: every item runs, then the first failure
     in list order is raised. *)
  if workers <= 1 then values (List.map outcome items)
  else
    let queue : (int * a) list Atomic.t =
      Atomic.make (List.mapi (fun index item -> (index, item)) items)
    in
    let results : (int * (b, string) result) list Atomic.t = Atomic.make [] in
    let finished = Semaphore.Counting.make 0 in
    let work () =
      let rec loop () =
        match take queue with
        | None -> ()
        | Some (index, item) ->
            add results (index, outcome item);
            loop ()
      in
      loop ();
      Semaphore.Counting.release finished
    in
    (* The calling domain works too, so progress never depends on a spawn. *)
    let spawned = ref 0 in
    for _ = 2 to workers do
      match Multicore.spawn work () with
      | Multicore.Spawned -> incr spawned
      | Multicore.Failed ((), _, _) -> ()
    done;
    work ();
    for _ = 0 to !spawned do
      Semaphore.Counting.acquire finished
    done;
    let ordered =
      List.sort
        (fun (left, _) (right, _) -> Int.compare left right)
        (Atomic.get results)
    in
    values (List.map snd ordered)
