(** Validate the reviewed Cranelift dependency boundary and retained notices
    against Cargo's complete, locked metadata graph. File access is supplied by
    the caller so failure cases can use an entirely owned fixture. *)

val check :
  read:(string -> string) ->
  files:(string -> string list) ->
  metadata:string ->
  notices:string ->
  (int, string) result
(** Return the number of third-party packages. Unknown licenses, missing grants,
    malformed metadata, and unapproved direct dependencies fail closed. *)
