@@ portable

(** Size-change termination analysis.

    A call is described by a matrix that relates each argument of the callee to
    each parameter of the caller. A set of functions terminates when, in the
    closure of all calls under composition, every idempotent call from a
    function to itself strictly decreases some argument. The library knows
    nothing about terms: the caller supplies the comparisons. *)

type order =
  | Unknown  (** No relation is known. *)
  | Le  (** The argument is not larger than the parameter. *)
  | Lt  (** The argument is strictly smaller than the parameter. *)

type matrix
(** Immutable. Rows are the callee's arguments, columns the caller's parameters. *)

exception Resource_exhausted

val compose_order : order -> order -> order
[@@zero_alloc]
(** Follow one comparison, then another. [Unknown] absorbs; [Lt] dominates. *)

val best : order -> order -> order
[@@zero_alloc]
(** The better of two comparisons between the same pair. *)

val matrix : rows:int -> columns:int -> (int -> int -> order) -> matrix

val matrix_rows :
  rows:int ->
  columns:int ->
  (int -> (int -> order -> unit) @ local -> unit) @ local ->
  matrix
(** Emit the known cells of each row in strictly increasing column order. An
    out-of-range or repeated column raises [Invalid_argument]. *)

val uses_dense_rows : rows:int -> columns:int -> bool
(** Whether enumerating all cells is suitable for the given dimensions. *)

val rows : matrix -> int
val columns : matrix -> int

val get : matrix -> int -> int -> order
[@@zero_alloc]
(** [Unknown] outside the matrix, so calls with missing arguments are safe. *)

val compose : first:matrix -> second:matrix -> matrix
(** The call [second] made from the callee of [first]: the callee of [second]
    related to the caller of [first]. *)

val equal : matrix -> matrix -> bool
val idempotent : matrix -> bool

val decreases : matrix -> bool
(** Some argument is strictly smaller than the parameter in its own position. *)

type t
(** A call graph under construction. Single owner. *)

val create : ?max_edges:int -> unit -> t
(** The closure can grow exponentially in the arity; [max_edges] (default
    20,000) bounds it. *)

val add : t -> caller:int -> callee:int -> matrix -> unit
(** Record a call. Duplicates are ignored. Raises [Resource_exhausted] at the
    edge limit. *)

val edges : t -> int

val check : t -> int option
(** Close the graph and return the least function that has an idempotent
    self-call without a decreasing argument, or [None] when every function
    terminates by this criterion. May raise [Resource_exhausted]. *)
