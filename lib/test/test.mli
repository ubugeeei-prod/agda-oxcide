val describe : string -> ((string -> (unit -> unit) -> unit) -> unit) -> unit
(** The callback registers cases through [it]. After registration, run them in
    the order declared and stop at the first failure. *)

exception Assertion_failed of string

val fail : string -> 'a
val failf : ('a, unit, string, 'b) format4 -> 'a
val require : bool -> string -> unit
val equal_int : expected:int -> int -> unit
val equal_string : expected:string -> string -> unit
val same : 'a -> 'a -> unit

val assert_eq : ?show:('a -> string) -> expected:'a -> 'a -> unit
(** Assert structural equality. Use [show] to render both values on a mismatch. *)

val measure_allocation :
  string -> iterations:int -> expected:int -> (unit -> int) -> unit
(** Check the result and reject allocation above 512 bytes for the entire
    measured region. GC counter overhead is included; the action must repeat
    enough operations to distinguish constant overhead from allocation per call. *)

val raises : expected:string -> matches:(exn -> bool) -> (unit -> unit) -> unit
val invalid_argument : (unit -> unit) -> unit
