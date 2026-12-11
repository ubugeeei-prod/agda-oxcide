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

val environment_with : (string * string option) list -> string array
(** The current process environment for a child, with each named variable
    replaced: [Some value] sets it and [None] removes it. Replacements come
    first, in the given order, followed by the other inherited entries. *)

val absolute : string -> string
(** A path that still names the same file after a change of working directory: a
    relative path is joined to the current directory. *)

val in_directory : string -> (unit -> 'a) -> 'a
(** Run an action with [directory] as the working directory, then restore the
    previous one, also when the action raises. *)

val with_directory : (string -> 'a) -> 'a
(** Own a private temporary directory and remove it, including on failure.
    Cleanup never follows symbolic links. *)
