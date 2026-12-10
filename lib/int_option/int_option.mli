@@ portable

type value = private int
type t = private int

val none : t

val of_int : int -> t
[@@zero_alloc strict]
(** Represent [max_int] as absent and every other integer as present. *)

val some : value -> t [@@zero_alloc strict]
val is_none : t -> bool [@@zero_alloc strict]
val matches : t -> value -> bool [@@zero_alloc strict]
val to_int : value -> int [@@zero_alloc strict]

val get : t -> value
[@@zero_alloc strict]
(** Return the integer or raise [Invalid_argument] for an absent value. *)
