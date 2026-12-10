type mode = Rich | Compact
type color = Auto | Always | Never
type t

val color_enabled :
  color -> interactive:bool -> no_color:bool -> term:string option -> bool

val create :
  ?clock:(unit -> float) ->
  mode:mode ->
  interactive:bool ->
  color:bool ->
  write:(string -> unit) ->
  unit ->
  t

val start : t -> string -> unit

val feed : t -> Exec.stream -> string -> unit
(** Accept arbitrary output chunks. Complete lines are formatted once; raw
    process capture remains the caller's responsibility. *)

val finish : t -> unit
val fail : t -> unit
