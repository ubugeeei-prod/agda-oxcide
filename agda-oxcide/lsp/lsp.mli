type t
(** A serial LSP session over the shared workspace. Full-text synchronization,
    versioned diagnostics, formatting edits, flat document symbols, and checked
    proof actions use the same cached syntax. Proof actions require negotiated
    support for code-action literals and versioned document edits. *)

type step = { messages : Json.t list; exit_code : int option }

type files = {
  includes : string list @@ global;
  read : string -> limit:int -> (Source.t option, Check.import_error) result
  @@ global;
}

val create : ?workspace:Workspace.t -> unit -> t
val receive : t -> string -> step

val handle : t -> Json.t -> step
(** An exited session ignores input and returns its recorded status. *)

val encode : Json.t -> string
(** Encode one outgoing message, substituting a protocol error when the original
    response exceeds the JSON rendering budget. *)

val run :
  ?files:files @ local ->
  t ->
  next:(unit -> string option) @ local ->
  send:(string -> unit) @ local ->
  int
(** Run a session over complete JSON bodies. The caller supplies framing and
    I/O. EOF without an exit notification returns status 1. An already exited
    session returns its recorded status without calling either callback. The
    optional file reader is scoped to this run. Paths are absolute and [None]
    means only that the candidate is absent. *)
