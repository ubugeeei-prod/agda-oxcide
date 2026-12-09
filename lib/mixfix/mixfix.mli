@@ portable

(** Mixfix operator names and precedence-climbing resolution.

    An operator name such as [if_then_else_] alternates holes, written [_], and
    name parts. This library splits such names and resolves a flat sequence of
    atoms into applications. It knows nothing about the atoms themselves. *)

type associativity = Left | Right | Non
type fixity = { associativity : associativity; level : float }

type notation = private {
  name : string;
  parts : string array;  (** Non-empty name parts, in order. *)
  leading : bool;  (** The name begins with a hole. *)
  trailing : bool;  (** The name ends with a hole. *)
  fixity : fixity;
}

exception Resource_exhausted

val default_fixity : fixity
(** Non-associative at level 20, tighter than every declared level in use. *)

val notation : string -> fixity -> notation option
(** [None] for a name without a hole, for the lone [_], and for a name with two
    adjacent holes. *)

val holes : notation -> int
(** The number of arguments the operator takes. *)

type 'atom token =
  | Atom of 'atom
  | Part of 'atom * string * notation list
      (** A name part with its spelling and the operators it may belong to. *)

type 'atom tree =
  | Leaf of 'atom
  | Apply of 'atom tree * 'atom tree list
  | Operator of string * 'atom * 'atom tree list
      (** The operator's name, the atom of its first part, and one argument per
          hole in order. *)

val resolve : ?max_steps:int -> 'atom token array -> ('atom tree, int) result
(** Parse the whole sequence. Application binds tighter than every operator;
    inner holes accept any expression; the outer holes of an infix operator
    follow its level and associativity; closed operators are atoms of
    applications. Candidates that share a first part are tried longest first.

    [Error position] is the furthest token at which no parse could continue.
    Backtracking is bounded by [max_steps] (default one million); exceeding it
    raises [Resource_exhausted]. *)
