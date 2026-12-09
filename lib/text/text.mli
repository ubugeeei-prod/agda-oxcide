@@ portable

type t
(** Immutable, well-formed UTF-8. Equality compares exact scalar sequences; it
    does not normalize Unicode or compare grapheme clusters. *)

exception Invalid_utf8 of int
(** The byte offset of the first malformed sequence. *)

val empty : t

val of_string : string -> t
[@@zero_alloc]
(** Validate once and borrow immutable storage without copying bytes. *)

val of_bytes : bytes -> t
(** Copy mutable input before validating it. *)

val to_string : t -> string [@@zero_alloc]
val byte_length : t -> int [@@zero_alloc]

val scalar_length : t -> int
[@@zero_alloc]
(** Count Unicode scalars in linear time. This is not a display width. *)

val equal : t -> t -> bool [@@zero_alloc]

type slice = private #{ text : t; byte_start : int; byte_length : int }

val slice : t -> byte_start:int -> byte_length:int -> slice
[@@zero_alloc]
(** Borrow a byte range whose endpoints are scalar boundaries. Both endpoints
    must be valid even for an empty range. No bytes are copied. The view retains
    its complete parent; use [detach] for a long-lived small value. *)

val subslice : slice -> byte_start:int -> byte_length:int -> slice
[@@zero_alloc]
(** Offsets are relative to the borrowed view. *)

val detach : slice -> t
(** Copy the selected bytes into independent immutable storage. A full-parent
    view may reuse its parent, since it retains no extra bytes. *)

type step = private #{ scalar : Uchar.t; next_byte_offset : int }

val next : slice -> byte_offset:int -> step
[@@zero_alloc]
(** Read a scalar and advance a relative byte cursor. End-of-view, continuation
    bytes, and out-of-range offsets raise [Invalid_argument]. *)

val fold_scalars : ('a -> Uchar.t -> 'a) -> 'a -> t -> 'a

val fold_slice : ('a -> Uchar.t -> 'a) -> 'a -> slice -> 'a
(** Traverse without allocating a scalar list or copying shrinking suffixes. *)

type buffer
(** Single-owner construction of valid UTF-8. Mutable bytes are never exposed. *)

val build : initial_capacity:int -> limit:int -> buffer
val clear : buffer -> unit [@@zero_alloc]
val append : buffer -> t -> unit
val append_slice : buffer -> slice -> unit
val append_scalar : buffer -> Uchar.t -> unit

val contents : buffer -> t
(** Publish an immutable copy. Later appends and clears cannot change it. *)
