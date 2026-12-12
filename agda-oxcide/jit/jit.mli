@@ portable

type value = Bool of bool | Nat of int

val run : Check.t -> entry:int -> (value, Scalar.error) result
(** Specialize a closed, checked scalar entry, execute its constant return on
    the host, and release the code. Both arms of a selector must be admissible. *)
