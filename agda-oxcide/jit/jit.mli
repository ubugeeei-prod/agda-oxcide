@@ portable

type value = Bool of bool | Nat of int

val run : Check.t -> entry:int -> (value, Scalar.error) result
(** Return the exact scalar of a closed, checked entry. Both arms of a selector
    must be admissible. *)

type residual =
  | Constant of value
  | Select of { if_false : value; if_true : value }

val specialize :
  Check.t ->
  entry:int ->
  argument:bool option ->
  (residual, Scalar.error) result
(** Reduce a unary Boolean function at a known or symbolic index. The result may
    belong to a checked Boolean-indexed family of Nat and Bool. *)

val interpret : residual -> bool -> value

type session
type compiled

val session : Check.t -> session

val prepare : session -> entry:int -> (compiled, Scalar.error) result
(** Cache up to sixteen entries per checked revision. Eviction preserves
    previously returned handles. *)

val call : compiled -> bool -> value

val origin : compiled -> Check.t * int
(** The checked snapshot and declaration that this handle pins. *)
