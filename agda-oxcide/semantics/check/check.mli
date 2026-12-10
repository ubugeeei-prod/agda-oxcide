@@ portable

type t
type kind = Lexical | Syntax | Typing | Resource

type diagnostic = {
  kind : kind;
  source : Source.t option;
      (** The exact source snapshot that owns the byte range, including imports. *)
  file : string option;
      (** The imported module's path when the failure is not in the checked
          source itself. Positions then refer to that file. *)
  start : int;
  length : int;
  line : int;
  column : int;
  message : string;
}

type loader = string -> (string * string) option
(** Resolve a module name to its path and source text. *)

val run :
  ?max_bytes:int ->
  ?max_steps:int ->
  ?solve:(Elab.goal -> Parse.expr -> Core.term option) ->
  ?path:string ->
  ?load:loader ->
  Source.t ->
  (t, diagnostic) result
(** Scan, parse, and check one source. Imports resolve through [load] first and
    then through the embedded builtin library; without a loader no file is read.
    Budgets default to 16 MiB of source and 100M kernel steps. Exhaustion is a
    [Resource] diagnostic, never a typing result. *)

val declarations : t -> int
(** Definitions published by the checked source, excluding its imports. *)

val scan : ?max_bytes:int -> Source.t -> (Lex.t, diagnostic) result
val parse : Lex.t -> (Parse.t, diagnostic) result

val from_syntax :
  ?max_steps:int ->
  ?solve:(Elab.goal -> Parse.expr -> Core.term option) ->
  ?path:string ->
  ?load:loader ->
  Parse.t ->
  (t, diagnostic) result
(** Check an existing source-owned syntax tree without lexing or parsing again. *)

val syntax : t -> Parse.t
val remaining_steps : t -> int
val lexical_diagnostic : Lex.t -> diagnostic option
