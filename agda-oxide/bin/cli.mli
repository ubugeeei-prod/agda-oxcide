val run : reader:Cli_io.reader -> console:Cli_io.console -> string array -> int
(** Execute a command with the supplied arguments, source reader and console.
    Returns the process exit status. *)

val batch_space_overhead :
  string array -> runtime_parameters:string option -> int option
(** The major heap's [space_overhead] for a process that runs these arguments,
    when it should differ from the runtime default. A one-shot command that
    checks modules ([check], [prove], [run], [build], and the [hir] and [clif]
    dumps) gets a larger value, which trades peak memory for less major
    collection work. The language server, the other commands, and a process
    whose [runtime_parameters] (the [OCAMLRUNPARAM] or [CAMLRUNPARAM] setting
    the runtime reads) already choose [o] get [None]. *)

type space_overhead_watch
(** Whether a one-shot check has lowered its [space_overhead]. *)

val space_overhead_watch : unit -> space_overhead_watch

val lowered_space_overhead :
  space_overhead_watch -> heap_words:int -> int option
(** After a major cycle of a check given [batch_space_overhead], the smaller
    [space_overhead] to switch to when [heap_words], the size of the major heap,
    exceeds 8 Mi words (64 MiB). Only the first such call returns it; every
    other call returns [None]. Without the switch, a long serial batch keeps
    about four times its live data. *)
