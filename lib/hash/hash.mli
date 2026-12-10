@@ portable

val int : seed:int -> int -> int
[@@zero_alloc strict]
(** Mix one word into a native integer state. *)

val slice : seed:int -> string @ local -> start:int -> length:int -> int
[@@zero_alloc strict]
(** Hash a half-open byte range using the supplied seed. The process-local
    result depends on byte order, and the call borrows the source storage.
    @raise Invalid_argument if the range lies outside the source. *)
