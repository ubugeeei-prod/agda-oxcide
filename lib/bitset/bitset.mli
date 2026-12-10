@@ portable

type t
(** A mutable set of integers in a fixed interval starting at zero. The set has
    one owner. Operations borrow it for the duration of the call. *)

val create : capacity:int -> t
(** An empty set. Raises [Invalid_argument] for a negative capacity or when its
    storage would exceed the runtime's byte sequence limit. *)

val capacity : t @ local -> int [@@zero_alloc strict]

val contains : t @ local -> int -> bool
[@@zero_alloc strict]
(** Indices outside the interval are absent. *)

val insert : t @ local -> int -> unit
[@@zero_alloc]
(** Raises [Invalid_argument] for an index outside the interval. *)

val remove : t @ local -> int -> bool
[@@zero_alloc]
(** Removes the bit and returns whether it was set. Raises [Invalid_argument]
    for an index outside the interval. *)

val clear : t @ local -> unit [@@zero_alloc strict]
val is_empty : t @ local -> bool [@@zero_alloc strict]
