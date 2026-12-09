type t
type diagnostic = { token : int; message : string }

exception Error of diagnostic
exception Resource_exhausted

type solver =
  Typing.expected ->
  string option list ->
  Lossless.expression ->
  Typing.term option

val check : ?max_steps:int -> ?solve:solver -> Lossless.t -> t
val declarations : t -> int

val typing : t -> Typing.t
(** The result owns its checked type environment; there is no process-global
    environment. *)
