val describe : string -> ((string -> (unit -> unit) -> unit) -> unit) -> unit
(** The callback registers cases through [it]. After registration, run them in
    the order declared and stop at the first failure. *)

(** {1 Assertions} *)

exception Assertion_failed of string
(** An assertion found a value other than the expected one. *)

val assert_eq : ?show:('a -> string) -> expected:'a -> 'a -> unit
(** Assert structural equality. Use [show] to render both values on a mismatch. *)

val equal_int : expected:int -> int -> unit
(** Assert integer equality and render both integers on a mismatch. *)

val equal_string : expected:string -> string -> unit
(** Assert string equality and render both strings, escaped, on a mismatch. *)

val same : 'a -> 'a -> unit
(** Assert physical identity. *)

val require : bool -> string -> unit
(** Fail with the message unless the condition holds. *)

val raises : expected:string -> matches:(exn -> bool) -> (unit -> unit) -> unit
(** Assert that the operation raises an exception accepted by [matches].
    [expected] names that exception in the diagnostics. *)

val invalid_argument : (unit -> unit) -> unit
(** Assert that the operation raises [Invalid_argument]. *)

val contains : string -> string -> bool
(** [contains text fragment] holds when [fragment] occurs in [text], as in
    [require (contains output "ready") "missing readiness"]. *)

val fail : string -> 'a
(** Raise [Assertion_failed] with the message. *)

val failf : ('a, unit, string, 'b) format4 -> 'a
(** Raise [Assertion_failed] with a formatted message. *)

(** {1 Allocation} *)

val measure_allocation :
  string -> iterations:int -> expected:int -> (unit -> int) -> unit
(** Check the result and reject allocation above 512 bytes for the entire
    measured region. GC counter overhead is included; the action must repeat
    enough operations to distinguish constant overhead from allocation per call. *)
