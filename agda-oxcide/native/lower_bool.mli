@@ portable

type t
(** One loop-free native function built from a checked Boolean computation. *)

type error = Unsupported of string | Resource_limit | Backend_error of string

val lower : Check.t -> entry:int -> (t, error) result
(** Lower a checked zero-argument global of type `Agda.Builtin.Bool.Bool`.
    Accepts its two nullary constructors, earlier closed Boolean definitions,
    and saturated applications of earlier unary and binary Boolean selectors
    with explicit, relevant parameters. A selector binds its arguments and can
    split exhaustively on already bound Boolean parameters. Its result
    expressions can use constructors, bound parameters, and earlier selectors.
    Application nodes, expressions in all branches, and each split after the
    first split of a call share the 256-visit budget. The command buffer holds
    at most 8,192 words. *)

val run : t -> (bool, error) result
(** Verify and execute the bounded native function. *)

val object_code : t -> (string, error) result
(** Verify and emit a host object exporting [agx_entry]. The entry takes no
    arguments and returns the Boolean as an I64 zero or one. *)

val dump : t -> (string, error) result
(** Produce a human-readable CLIF dump using the pinned Cranelift writer. *)
