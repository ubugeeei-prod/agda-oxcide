type mode = Rich | Compact
type t

val create : mode:mode -> interactive:bool -> write:(string -> unit) -> t
val start : t -> string -> unit

val feed : t -> Exec.stream -> string -> unit
(** Accept arbitrary output chunks. Complete lines are formatted once; raw
    process capture remains the caller's responsibility. *)

val finish : t -> unit
val fail : t -> unit
