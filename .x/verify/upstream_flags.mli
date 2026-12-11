(** The supported type-checking options from an upstream regression's [.flags]
    file. *)

type t

val default : t
val read : string -> (t, string) result
val agda : t -> string list
val agx : t -> string list
