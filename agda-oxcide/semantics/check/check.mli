type t
type kind = Lexical | Syntax | Typing | Resource

type diagnostic = {
  kind : kind;
  start : int;
  length : int;
  line : int;
  column : int;
  message : string;
}

val run :
  ?max_bytes:int ->
  ?max_steps:int ->
  ?solve:Structural.solver ->
  Source.t ->
  (t, diagnostic) result

val declarations : t -> int
val scan : ?max_bytes:int -> Source.t -> (Lex.t, diagnostic) result
val parse : Lex.t -> (Lossless.t, diagnostic) result

val from_lossless :
  ?max_steps:int ->
  ?solve:Structural.solver ->
  Lossless.t ->
  (t, diagnostic) result
(** Check an existing source-owned view without lexing or parsing again. *)

val syntax : t -> Lossless.t
val remaining_steps : t -> int
val lexical_diagnostic : Lex.t -> diagnostic option
