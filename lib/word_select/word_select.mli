@@ portable

type t : value mod contended portable
(** Immutable executable code owned by the handle. The last reference keeps its
    read-execute mapping alive across calls and garbage collections. *)

val compile : if_false:int -> if_true:int -> t option
(** Materialize a function selecting between two machine integers. [None] means
    executable memory or the host encoding is unavailable. *)

val call : t -> bool -> int
