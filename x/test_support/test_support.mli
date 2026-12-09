type case
(** Small, dependency-free assertions and named behavioral cases. *)

exception Assertion_failed of string

val fail : string -> 'a
val failf : ('a, unit, string, 'b) format4 -> 'a
val require : bool -> string -> unit
val equal_int : expected:int -> int -> unit
val equal_string : expected:string -> string -> unit
val same : 'a -> 'a -> unit

val measure_allocation :
  string -> iterations:int -> expected:int -> (unit -> int) -> unit
(** Check the result and reject allocation above 512 bytes for the entire
    measured region. GC counter overhead is included; the action must repeat
    enough operations to distinguish constant overhead from allocation per call. *)

val raises : expected:string -> matches:(exn -> bool) -> (unit -> unit) -> unit
val invalid_argument : (unit -> unit) -> unit
val case : string -> (unit -> unit) -> case
val run : string -> case list -> unit
