@@ portable

val scalar : string -> char -> start:int -> length:int -> int
[@@zero_alloc]
(** Byte search primitives with identical half-open range semantics. Return the
    absolute index of the first match, or the range end on a miss. *)

val swar : string -> char -> start:int -> length:int -> int
[@@zero_alloc]
(** Seven byte lanes in a native 63-bit integer. This is SWAR, not SIMD. It is
    an explicit alternative until representative benchmarks justify dispatch. *)

val printable_ascii :
  string @ local -> start:int -> stop:int -> first:char -> second:char -> int
[@@zero_alloc]
(** Return the first position outside printable ASCII or matching either
    delimiter, within [start, stop). Return [stop] when the range matches. *)
