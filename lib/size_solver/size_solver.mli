@@ portable

(** Agda 2.8.0's solver for size constraints under hypotheses
    (Agda.TypeChecking.SizedTypes.WarshallSolver).

    Sizes are rigid variables, flexible variables (metavariables), constants and
    ∞, each plus an offset. Hypotheses such as [j < i] come from the typing
    context; constraints relate sizes that mention flexible variables. The
    library knows nothing about terms: the caller numbers rigid and flexible
    variables. *)

type cmp = Lt | Le

type expr =
  | Const of int  (** The constant [n]. *)
  | Rigid of int * int  (** A rigid variable plus an offset. *)
  | Infinity
  | Flex of int * int  (** A flexible variable plus an offset. *)

type constraint_ = { left : expr; cmp : cmp; right : expr }

exception Resource_exhausted
(** The work bound of {!solve} was reached. This is not an unsolvable problem. *)

val consistent : constraint_ -> bool
(** [false] when the constraint alone is contradictory, such as [∞ ≤ i]
    (upstream's [simplify1]). *)

val solve :
  ?budget:int ->
  hypotheses:constraint_ list ->
  constraint_ list ->
  ((int * expr) list, string) result
(** Solve for the flexible variables as upstream's [iterateSolver]: a flexible
    variable with lower bounds gets their least upper bound relative to the
    hypotheses, otherwise the greatest lower bound of its upper bounds. A
    flexible variable with neither stays unsolved. [Error] explains an
    inconsistency between the constraints or with the hypotheses. Raises
    {!Resource_exhausted} after [budget] steps. *)
