@@ portable

(** Unsigned 128-bit naturals. Each value owns a fixed-size immutable encoding.
    All arithmetic is exact within the bound. *)

type t : immutable_data

val of_int : int -> t
(** Raises [Invalid_argument] for a negative input. *)

val to_int : t -> int option

val of_digits : radix:int -> string -> t option
(** Digits in radix 2 to 16, optionally separated by single underscores. Returns
    [None] for malformed or out-of-range input. *)

val to_string : t -> string
val compare : t -> t -> int [@@zero_alloc strict]
val add : t -> t -> t option

val mul : t -> t -> t option
(** Addition and multiplication return [None] on overflow. *)

val sub : t -> t -> t
(** Subtraction saturates at zero. *)

val div_mod : t -> t -> (t * t) option
(** Returns [None] exactly for a zero divisor. *)

val of_word : high:int -> low:int -> t

val low_word : t -> int * int
(** The low 64 bits, as two unsigned 32-bit halves on 64-bit hosts. *)
