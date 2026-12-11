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

val start : ?announce:bool -> ?since:float -> t -> string -> unit
(** Begin a phase. [since] dates work that began earlier on the same clock, such
    as a build that ran concurrently with previous phases. *)

val update : t -> completed:int -> total:int -> string -> unit

val feed : t -> Exec.stream -> string -> unit
(** Accept arbitrary output chunks. Complete lines are formatted once; raw
    process capture remains the caller's responsibility. *)

val finish : ?detail:string -> t -> unit
val fail : t -> unit

val failure_excerpt : limit:int -> stdout:string -> stderr:string -> string
(** Prefer the first compiler or test diagnostic. Keep the excerpt within
    [limit] bytes. The caller retains both complete streams. *)
