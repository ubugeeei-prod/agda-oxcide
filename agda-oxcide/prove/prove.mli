type solution = { token : int; replacement : string }

type t = {
  checked : Check.t;
  solutions : solution list;
  remaining_search : int;
}

val run :
  ?max_bytes:int ->
  ?max_steps:int ->
  ?max_search:int ->
  ?max_goals:int ->
  ?path:string ->
  ?load:Check.loader ->
  Source.t ->
  (t, Check.diagnostic) result
(** Bounded function-introduction and assumption search. The elaborator accepts
    a candidate only after its kernel checker confirms the candidate's type, so
    a published solution is part of a completely checked definition. *)

val from_syntax :
  ?max_steps:int ->
  ?max_search:int ->
  ?max_goals:int ->
  ?path:string ->
  ?load:Check.loader ->
  Parse.t ->
  (t, Check.diagnostic) result
