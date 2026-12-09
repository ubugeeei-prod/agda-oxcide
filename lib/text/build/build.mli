@@ portable

type t
(** A reusable, single-owner text buffer. Published strings never alias it. *)

val create : initial_capacity:int -> limit:int -> t
val length : t -> int [@@zero_alloc]
val capacity : t -> int [@@zero_alloc]
val clear : t -> unit [@@zero_alloc]
val append_slice : t -> string -> start:int -> length:int -> unit
val append : t -> string -> unit

val append_scalar : t -> Uchar.t -> unit
(** Append a scalar's UTF-8 encoding. Refuse capacity exhaustion before writing. *)

val append_bytes_slice : t -> bytes -> start:int -> length:int -> unit
val contents : t -> string
