type t
(** A serial LSP session over the shared workspace. Full-text synchronization,
    versioned diagnostics, formatting edits, flat document symbols, and checked
    proof actions use the same cached syntax. Proof actions require negotiated
    support for code-action literals and versioned document edits. *)

type step = { messages : Json.t list; exit_code : int option }

val create : ?workspace:Workspace.t -> unit -> t
val receive : t -> string -> step
val handle : t -> Json.t -> step

val encode : Json.t -> string
(** Encode one outgoing message, substituting a protocol error when the original
    response exceeds the JSON rendering budget. *)
