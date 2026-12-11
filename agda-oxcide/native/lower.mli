@@ portable

type t
(** A lowered, loop-free computation with a zero-argument entry. *)

type value = Bool of bool | Nat of int
type error = Unsupported of string | Limit of string | Backend_error of string

val lower : Check.t -> entry:int -> (t, error) result
(** Admit a checked entry through the bounded Bool or Nat lowering. *)

val run : t -> (value, error) result
(** Verify and execute one lowered computation, then release its code. *)

val dump : t -> (string, error) result
(** Verify the same computation and return a human-readable CLIF dump. *)
