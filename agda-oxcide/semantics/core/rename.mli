@@ portable

val position : int -> (int * int) list @ local -> int or_null
[@@zero_alloc strict]

val mapped : int -> (int * int) list @ local -> bool [@@zero_alloc strict]
val projected_key : int -> int -> int
val repeated : int
val frozen_key : int -> int
val full_context : int -> Term.spine -> bool [@@zero_alloc strict]

val invert : Term.t -> Term.spine -> (int * (int * int) list) option @ local
(** The inverse is borrowed scratch, allocated in the caller's region. It cannot
    become part of the persistent term or metavariable store. *)

val free_variables : int -> Term.term -> int list

val rename :
  Term.t ->
  int ->
  int ->
  int ->
  (int * int) list @ local ->
  Term.value ->
  Term.term

val rename_full : Term.t -> int -> int -> Term.value -> Term.term

type solution = { arity : int; body : Term.term @@ global }

val rename_specialized_level :
  Term.t -> int -> int -> Term.spine -> Term.value -> solution option @ local
(** Retain the original argument positions for a level solution. A nullary
    constructor that refined one of those arguments has no variable to map. *)

val rename_pattern :
  Term.t -> int -> int -> Term.spine -> Term.value -> solution option @ local
(** Rename a supported pattern. The inverse is reclaimed before this call
    returns. The returned term can be retained. *)
