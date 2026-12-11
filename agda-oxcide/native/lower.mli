@@ portable

type t
(** A lowered, loop-free computation with a zero-argument entry. *)

type value = Bool of bool | Nat of int
type result_kind = Bool_result | Nat_result
type object_file = { bytes : string; result_kind : result_kind }
type error = Unsupported of string | Limit of string | Backend_error of string

val lower : Check.t -> entry:int -> (t, error) result
(** Admit a checked entry through the bounded Bool or Nat lowering. *)

val run : t -> (value, error) result
(** Verify and execute one lowered computation, then release its code. *)

val dump : t -> (string, error) result
(** Verify the same computation and return a human-readable CLIF dump. *)

val object_code : max_bytes:int -> t -> (string, error) result
(** Emit a verified host object that exports [agx_entry], a function with no
    arguments and an I64 result. Booleans return zero or one. *)

val object_file : max_bytes:int -> t -> (object_file, error) result
(** Emit the same object together with the kind of its result. *)
