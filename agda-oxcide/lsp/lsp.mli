type t
(** A serial LSP session over the shared workspace. Full-text synchronization,
    versioned diagnostics, formatting edits, flat document symbols, and checked
    proof actions use the same cached syntax. Proof actions require negotiated
    support for code-action literals and versioned document edits. *)

type step = { messages : Json.t list; exit_code : int option }

val create : ?workspace:Workspace.t -> unit -> t
val receive : t -> string -> step

val handle : t -> Json.t -> step
(** An exited session ignores input and returns its recorded status. *)

val encode : Json.t -> string
(** Encode one outgoing message, substituting a protocol error when the original
    response exceeds the JSON rendering budget. *)

val run :
  t ->
  next:(unit -> string option) @ local ->
  send:(string -> unit) @ local ->
  int
(** Run a session over complete JSON bodies. The caller supplies framing and
    I/O. EOF without an exit notification returns status 1. An already exited
    session returns its recorded status without calling either callback. *)
