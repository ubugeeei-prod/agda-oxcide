(** Mutation schemata for OxCaml sources.

    Every mutant of a file is compiled into one program: each mutation site is
    wrapped so that it behaves as written unless the environment variable
    [AGX_MUTANT] names its identifier. Sites are found with the compiler's own
    parser, but the output is spliced from the original bytes, so syntax the
    printer might not reproduce is kept exactly. Each wrapper evaluates every
    operand once, so nested sites do not multiply the text. *)

type span = { start : int; stop : int }
(** Byte offsets, [start] inclusive and [stop] exclusive. *)

type kind =
  | Flip  (** Negate a boolean: [true], [false], [not e], or a condition. *)
  | Literal of string  (** Replace an integer literal by this text. *)
  | Skip_call  (** Do not run a call whose value is discarded. *)
  | Binary of { left : span; right : span; operator : string; other : string }
      (** Evaluate both operands once and apply [other] instead. *)
  | Drop_right of { left : span; right : span; conjunction : bool }
      (** [l && r], or [l || r] without [conjunction], becomes [l]. *)

type site = {
  id : int;
  span : span;
  kind : kind;
  line : int;  (** From 1. *)
  column : int;  (** From 0, in bytes. *)
  description : string;
}

exception Syntax_error of string

val sites : first:int -> string -> site list
(** Mutation sites of an implementation, numbered from [first] in the order of
    the source. Integer literals passed to a [create] or [make] function are
    capacities and are skipped, as is any expression or binding marked
    [[\@no_mutation]]. Raises [Syntax_error] when the source does not parse. *)

type instrumented = { text : string; regions : (int * span) list }
(** The program and, for each site kept, the bytes of its wrapper. *)

val instrument : string -> site list -> instrumented
(** Wrap the given sites of a source. Sites that do not nest properly inside the
    others are left out. Without sites the source is returned unchanged. *)

val site_at : instrumented -> line:int -> column:int -> int option
(** The innermost site whose wrapper contains a position of the program. *)

type location = { file : string; line : int; column : int }

val errors : string -> location list
(** The positions of compiler errors, not warnings, in a build's output. *)
