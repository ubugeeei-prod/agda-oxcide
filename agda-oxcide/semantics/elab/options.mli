@@ portable

(** The Agda pragma options of one module.

    A module's [OPTIONS] pragmas are parsed in order into one immutable value,
    with the option semantics of pinned Agda 2.8.0. The value then answers the
    questions the checker asks: what [--safe] forbids, which settings agx cannot
    honour, and whether an imported module was checked with compatible options. *)

type t : immutable_data

val default : t
(** The options of a module without [OPTIONS] pragmas. *)

val apply : t -> string list -> (t, string) result
(** Apply the words of one [OPTIONS] pragma, left to right. An unrecognized,
    removed, or malformed option is an error, with Agda's message. *)

val unsafe : t -> string option
(** Agda's [SafeFlagPragma] error when the options include [--safe] and a
    setting that it forbids. Agda asks after every [OPTIONS] pragma, so a later
    pragma cannot take back an unsafe setting. *)

val unsupported : t -> string option
(** The first setting whose effect agx does not implement. A module with such a
    setting is refused, not checked under weaker assumptions. *)

val incompatible_import : current:t -> imported:t -> string -> string option
(** Agda's [InfectiveImport] or [CoInfectiveImport] error for importing the
    named module, checked with [imported], into a module checked with [current]. *)

val safe : t -> bool
val without_k : t -> bool
val guardedness : t -> bool
val postfix_projections : t -> bool

val qualified_instances : t -> bool
(** Whether instances in scope only under a qualified name are candidates. *)

val backtracking_instance_search : t -> bool
(** Whether a candidate's instance arguments are searched for before it is
    accepted, [--backtracking-instance-search]. *)

val instance_search_depth : t -> int
(** The bound on nested instance searches, [--instance-search-depth]. *)
