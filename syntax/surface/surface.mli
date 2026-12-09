type visibility = Explicit | Implicit
type binder = private { name : int option; visibility : visibility }

type pattern = private
  | Name_pattern of { name : int; visibility : visibility }
  | Apply_pattern of {
      name : int;
      visibility : visibility;
      arguments : pattern list;
      first : int;
      last : int;
    }

val pattern_visibility : pattern -> visibility
val pattern_name : pattern -> int

type expression = private {
  tokens : Lexer.t;
  first : int;
  last : int;
  form : form;
}

and form =
  | Name of int
  | Goal
  | Group of expression
  | Function of binder * expression * expression
  | Lambda of binder * expression
  | Application of visibility * expression * expression

type clause = private { parameters : pattern list; body : expression }

type definition = private {
  name : int;
  signature : expression;
  parameters : pattern list;
  body : expression;
  additional_clauses : clause list;
}

type constructor = private { name : int; signature : expression }

type datatype = private {
  name : int;
  signature : expression;
  constructors : constructor list;
}

type declaration = Definition of definition | Datatype of datatype
type t
type diagnostic = { token : int; message : string }

exception Error of diagnostic
exception Resource_exhausted

val parse : ?max_depth:int -> ?max_nodes:int -> Lexer.t -> t
val tokens : t -> Lexer.t
val declarations : t -> declaration list

val tree : t -> Tree.green
(** Materialize the lossless green tree on first access and reuse it thereafter. *)

val module_name : t -> int list
