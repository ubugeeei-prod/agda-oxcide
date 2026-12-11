@@ portable

(** The steps shared by the closed Bool and Nat lowerings: admit earlier checked
    definitions, refuse what they cannot represent, and drive the backend over
    one zero-argument entry. *)

type refusal = Unsupported of string | Resource_limit

exception Refused of refusal
(** Raised without a backtrace while a lowering emits code. *)

val unsupported : string -> 'a
(** Refuse a construct the lowering cannot represent. *)

val definition : Check.t -> int -> Core.term * Core.definition @ shared
(** Read the checked type and definition of a global. Refuses an id outside the
    checked HIR. *)

val earlier : owner:int -> int -> unit
(** Refuse a reference that does not precede the definition using it. *)

type t = { program : Cranelift.t; entry : Cranelift.func }

val create : unit -> t * Cranelift.block
(** Reserve at most 8,192 builder words for one zero-argument entry and return
    the entry's first block. *)

(** The backend operations report a Cranelift failure as its message. *)

val run : t -> (int64, string) result
(** Verify and execute the entry. *)

val object_code : t -> (string, string) result
(** Verify and emit a host object exporting the entry as [agx_entry]. *)

val dump : t -> (string, string) result
(** Produce a human-readable CLIF dump using the pinned Cranelift writer. *)
