type 'a measurement = {
  result : 'a;
  wall_ns : int64;
  cpu_ns : float;
  allocated_bytes : float;
}

val measure : iterations:int -> (int -> 'a) @ local -> 'a measurement
(** Run one batch between clock and allocation readings. *)

val check_checksum :
  name:string -> iterations:int -> results:int array -> int -> unit
(** Check the sum of the first [iterations] results in a repeated cycle. The
    cycle must be nonempty and [iterations] must be nonnegative. *)

type heap = Minor | Major

val sample_allocations :
  sampling_rate:float ->
  iterations:int ->
  (int -> 'a) @ local ->
  'a * ((heap * Printexc.raw_backtrace) * int) list
(** Run one batch with Memprof and count sampled words by heap and stack, in
    descending order of sample count. The batch must own the profiler. *)
