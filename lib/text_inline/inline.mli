@@ portable

type t : (value & value_or_null) mod portable
(** Owned immutable bytes carried as two unboxed fields. Short strings store
    their length and bytes in one native integer. Longer strings share an
    immutable backing string. Records can embed this layout in their fields. *)

val max_inline_bytes : int
(** Seven on a 64-bit native platform. *)

val of_string : string -> t
[@@zero_alloc strict]
(** Pack a short string or retain the same immutable string. *)

val of_short_slice : string @ local -> start:int -> length:int -> t
[@@zero_alloc strict]
(** Own the specified bytes without retaining the source. Raise
    [Invalid_argument] if the range is invalid or exceeds [max_inline_bytes]. *)

val copy_slice : string @ local -> start:int -> length:int -> t
(** Own a borrowed byte range. A short range is packed inline. A longer range is
    copied into a fresh string. Raise [Invalid_argument] for invalid ranges. *)

val length : t -> int [@@zero_alloc strict]

val get : t -> int -> char
[@@zero_alloc strict]
(** Read one byte. Raise [Invalid_argument] for an out-of-range index. *)

val equal : t -> t -> bool [@@zero_alloc strict]

val blit : t -> into:bytes @ local -> at:int -> unit
[@@zero_alloc strict]
(** Copy all bytes to an existing buffer. Raise [Invalid_argument] if they do
    not fit. *)

val to_string : t -> string
(** Return the shared spill string, reuse the empty string, or allocate a string
    containing the nonempty inline bytes. *)
