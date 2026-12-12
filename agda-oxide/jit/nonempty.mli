@@ portable

type t

val of_naturals : int iarray -> t option
(** Accept a nonempty immutable vector of representable naturals. *)

val head : t -> int

val project : Check.t -> entry:int -> t -> int * int
(** Specialize both Boolean arms after checking the constructor telescopes and
    the successor index. Raises [Scalar.Refused] for unsupported terms. *)
