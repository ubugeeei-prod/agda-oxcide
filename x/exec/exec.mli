type status = Exited of int | Signaled of int | Timed_out
type result = { status : status; stdout : string; stderr : string }

val with_directory : (string -> 'a) -> 'a
(** Own a private temporary directory and remove it, including on failure.
    Cleanup never follows symbolic links. *)

val run :
  ?environment:string array ->
  ?input:string ->
  ?timeout:float ->
  ?max_output:int ->
  string list ->
  result
(** Execute an argument vector directly, without shell parsing. Input and
    captured output use private files, avoiding pipe-capacity deadlocks. The
    direct child is reaped on completion, timeout, and capture failure. *)

val contains : string -> string -> bool
