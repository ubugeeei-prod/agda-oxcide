@@ portable

type t = { program : Cranelift.t; entry : Cranelift.func }

val create : unit -> t * Cranelift.block
(** Reserve at most 8,192 builder words for one zero-argument entry and return
    the entry's first block. *)

(** The backend operations report a Cranelift failure as its message. *)

val object_code : t -> (string, string) result
(** Verify and emit a host object exporting the entry as [agx_entry]. *)

val dump : t -> (string, string) result
(** Produce a human-readable CLIF dump using the pinned Cranelift writer. *)

val lower : Scalar.kind -> Check.t -> entry:int -> t

val lower_into : Cranelift.t -> Scalar.kind -> Check.t -> entry:int -> t
(** Append the same checked entry to a caller-owned object module. *)
