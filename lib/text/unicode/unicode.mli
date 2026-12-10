@@ portable

(** Unicode 15.1 character properties and simple case mappings. Out-of-range
    integers have no properties and map to themselves. *)

val ascii_control_names : string iarray
(** Standard names for ASCII codes 0 through 31, in code order. *)

val is_lower : int -> bool [@@zero_alloc strict]
val is_alpha : int -> bool [@@zero_alloc strict]
val is_print : int -> bool [@@zero_alloc strict]
val is_space : int -> bool [@@zero_alloc strict]
val to_upper : int -> int [@@zero_alloc strict]
val to_lower : int -> int [@@zero_alloc strict]
