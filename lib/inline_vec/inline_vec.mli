@@ portable

type ('a : value non_float)
     t :
     (value_or_null & value_or_null & value_or_null)
     mod everything
     with 'a or_null
     with 'a iarray or_null
(** A fixed-length vector with inline storage for up to two elements. Its
    unboxed representation can be stored directly in a record field. *)

val empty : unit -> 'a t [@@zero_alloc strict]
val singleton : 'a -> 'a t [@@zero_alloc strict]
val pair : 'a -> 'a -> 'a t [@@zero_alloc strict]

val of_array : 'a array -> 'a t
(** Own a shallow snapshot of the elements. For three or more elements, copy
    into an immutable array. *)

val length : 'a t -> int [@@zero_alloc strict]

val get : 'a t -> int -> 'a or_null
[@@zero_alloc strict]
(** Return the element at the zero-based position, or [Null] outside the vector. *)
