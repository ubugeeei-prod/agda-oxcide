(** A copy of the working tree in which development tools build rewritten
    sources, so that the working tree and its build directory are never changed.

    A tool that instruments sources calls [synchronize] once and then [build]
    with the files it rewrites. When a rewritten region does not compile, the
    compiler's position names it; that region is left out and the build is tried
    again. *)

exception Failed of string

type region = { id : int; start : int; stop : int }
(** A rewritten part of a file's text: byte offsets, [start] inclusive and
    [stop] exclusive. *)

type file = { path : string; text : string; regions : region list }
(** A file of the mirror, by its path from the root of the working tree. *)

val synchronize : root:string -> unit
(** Copy the [sources] below [root], writing only those that differ so that the
    mirror's build stays incremental, and link the submodules. Allocation checks
    are turned off in the copy: a rewritten function may allocate where the
    source does not. Raises [Failed] when Git does not answer. *)

val sources : unit -> string list
(** The tracked and the unignored files of the current directory's repository,
    by their paths from its root. Submodules, build directories, and the files
    that describe the repository to Git are left out: the copy is not one.
    Raises [Failed] when Git does not answer. *)

val build :
  root:string ->
  string list ->
  (skip:(string -> int -> bool) -> file list) ->
  (string * int) list
(** [build ~root arguments render] places the files that [render] gives and runs
    [dune build arguments] in the mirror, in the release profile. While the
    build fails at positions inside regions, those regions are added to [skip],
    by path and identifier, and the files are rendered again. Returns the
    regions skipped. Raises [Failed] with the build's output when it fails
    anywhere else. *)

val place : root:string -> string -> string -> unit
(** Write the text of a path below [root] unless it is already there. *)

type location = { file : string; line : int; column : int }
(** A position in a build's output: the line from 1 and the byte column from 0. *)

val errors : string -> location list
(** The positions of compiler errors, not warnings, in a build's output. *)

val region_at : file -> line:int -> column:int -> int option
(** The innermost region of a file that contains a position. An error that
    starts before every region around its position is about the first region
    after it on its line. *)
