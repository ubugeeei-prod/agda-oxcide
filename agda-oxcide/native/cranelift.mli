@@ portable

(** A bounded command buffer for Cranelift's in-memory builder API. All values
    and function results currently have type I64. Builders have one owner. *)

type t
type func
type block
type value
type binary = Add | Sub | Mul | And | Or | Xor
type comparison = Equal | Not_equal | Signed_less | Unsigned_less

exception Error of string

val create : ?max_words:int -> unit -> t
val declare : t -> parameters:int -> func
val block : func -> parameters:int -> block * value array
val iconst : block -> int -> value
val binary : block -> binary -> value -> value -> value
val compare : block -> comparison -> value -> value -> value
val call : block -> func -> value array -> value
val jump : block -> block -> value array -> unit
val branch : block -> value -> yes:block -> no:block -> unit
val return : block -> value -> unit

val run : t -> entry:func -> int64
(** Verify, compile, execute a zero-argument function, then release its code.
    This internal API assumes execution terminates; runtime fuel belongs to the
    language lowering. No external symbols or memory operations are exposed. *)

val object_code : t -> entry:func -> string
(** Compile the same module to a host object exporting [agx_entry]. The result
    is binary object data, never textual or serialized intermediate code. *)

val dump : t -> entry:func -> string
(** A human-readable CLIF dump of all verified functions for inspection and
    snapshot review. The pinned Cranelift writer controls formatting and retains
    the host calling convention. Use the in-memory builder for integrations and
    production compilation. Raises [Error] if verification fails or the output
    exceeds 1 MiB. *)
