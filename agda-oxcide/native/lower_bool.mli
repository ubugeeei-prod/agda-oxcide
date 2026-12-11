@@ portable

type t
(** One loop-free native function built from a checked Boolean computation. *)

type error = Unsupported of string | Resource_limit | Backend_error of string

val lower : Check.t -> entry:int -> (t, error) result
(** Lower a checked zero-argument global of type `Agda.Builtin.Bool.Bool`.
    Accepts its two nullary constructors, earlier closed Boolean definitions,
    and applications of earlier explicit unary Boolean selectors. A selector
    returns an expression or splits exhaustively on its receiver. Its result
    expressions can use constructors, the receiver, and earlier selectors. All
    emitted branches share the budget of 256 expression visits and 8,192 command
    words. *)

val run : t -> (bool, error) result
(** Verify and execute the bounded native function. *)

val object_code : t -> (string, error) result
(** Verify and emit a host object exporting [agx_entry]. The entry takes no
    arguments and returns the Boolean as an I64 zero or one. *)

val dump : t -> (string, error) result
(** Produce a human-readable CLIF dump using the pinned Cranelift writer. *)
