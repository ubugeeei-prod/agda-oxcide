@@ portable

type t
(** A checked, loop-free native computation of a bounded natural. *)

type error =
  | Unsupported of string
  | Out_of_range
  | Resource_limit
  | Backend_error of string

val lower : Check.t -> entry:int -> (t, error) result
(** Lower a checked, zero-argument definition of builtin Nat. Accepts literals,
    zero, successor, earlier closed definitions, and saturated applications of
    the checked natural addition, multiplication, and subtraction builtins.
    Every intermediate value must fit in [0, max_int]. Subtraction truncates at
    zero. Lowering visits at most 256 expressions and reserves at most 8,192
    builder words. *)

val run : t -> (int, error) result
(** Execute verified code and return its bounded natural result. *)

val object_code : t -> (string, error) result
(** Emit a verified host object exporting the zero-argument I64 [agx_entry]. *)

val dump : t -> (string, error) result
(** Produce a human-readable CLIF dump using the pinned Cranelift writer. *)
