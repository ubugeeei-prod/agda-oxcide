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

val batch_space_overhead_at : heap_words:int -> int option
(** The [space_overhead] that a one-shot check given [batch_space_overhead]
    switches to, once, when its major heap holds [heap_words] words: a smaller
    value above 8 Mi words (64 MiB), and [None] below. Without the switch, a
    long serial batch keeps about four times its live data. *)
