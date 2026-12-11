type status = Exited of int | Signaled of int | Timed_out
type result = { status : status; stdout : string; stderr : string }
type stream = Stdout | Stderr

val run :
  ?environment:string array ->
  ?input:string ->
  ?timeout:float ->
  ?max_output:int ->
  ?on_output:(stream -> string -> unit) ->
  string list ->
  result
(** Execute an argument vector directly, without shell parsing. Input and
    captured output use private files, avoiding pipe-capacity deadlocks. The
    direct child is reaped on completion, timeout, and capture failure.
    [on_output] observes chunks while the child runs, preserving byte order
    within each stream. The final result still contains both complete streams
    within the configured limit. Callback exceptions stop and reap the child. *)

val with_directory : (string -> 'a) -> 'a
(** Own a private temporary directory and remove it, including on failure.
    Cleanup never follows symbolic links. *)

val contains : string -> string -> bool
(** [contains text fragment] holds when [fragment] occurs in [text]. Tests use
    it to look for a fragment in captured output. *)
