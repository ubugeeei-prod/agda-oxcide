type visibility = Explicit | Implicit

type term =
  | Var of int
  | Global of int
  | Sort of int
  | Pi of visibility * term * term
  | Lam of visibility * term
  | App of visibility * term * term
  | Elim of {
      datatype : int;
      universe : int;
      motive : term;
      branches : term list;
      scrutinee : term;
    }
      (** [Elim] branches follow declaration order. Each constructor field
          introduces its original visibility; every direct recursive field is
          followed by an explicit induction hypothesis. The motive maps the
          datatype to [Sort universe]. *)

type error =
  | Unbound_variable of int
  | Unknown_global of int
  | Expected_type
  | Cannot_infer_lambda
  | Not_a_function
  | Visibility_mismatch
  | Type_mismatch
  | Invalid_universe
  | Expected_datatype
  | Expected_constructor
  | Constructor_result
  | Constructor_universe
  | Recursive_field
  | Opaque_global
  | Branch_count

exception Error of error
exception Constructor_error of int * error

type resource = Steps | Depth | Globals | Constructors | Fields

exception Resource_exhausted of resource

type t
type expected

val create : ?max_steps:int -> ?max_depth:int -> ?max_globals:int -> unit -> t
val globals : t -> int
val remaining_steps : t -> int

val define : t -> type_:term -> body:term -> int
(** Validate the annotation and body before publishing an acyclic definition.
    References can only name earlier checked globals. *)

val define_data :
  t -> level:int -> constructors:(int -> term list) -> int * int list
(** Atomically validate an unparameterized datatype and its constructor types.
    The callback builds types using the provisional datatype ID; public checking
    APIs are unavailable until publication. Fields must fit the declared
    universe. Recursive occurrences are currently restricted to direct fields.
    Limits: 1024 constructors and 256 fields, in addition to shared work/depth
    and global quotas. Failure rolls back all new bindings, preserving spent
    fuel. *)

type constructor_view = private #{ datatype : int; ordinal : int; fields : int }
type field_view = private #{ visibility : visibility; recursive : bool }

val datatype_level : t -> int -> int

val sort_level : t -> term -> int
(** Validate a type expression that reduces to a universe, including aliases. *)

val constructors : t -> int -> int list
val constructor : t -> int -> constructor_view [@@zero_alloc]

val field : t -> constructor:int -> int -> field_view
[@@zero_alloc]
(** Read checked metadata without exposing mutable signature storage. *)

val prepare : t -> term -> expected
val visibility : expected -> visibility option
val locals : expected -> int

val accepts : expected -> term -> bool
(** Check an open candidate against the cursor's typed local context. Refusal
    consumes work; resource exhaustion propagates instead of becoming false. *)

val enter : expected -> expected
(** Open a dependent codomain with a fresh neutral local. *)

type split = private {
  visibility : visibility;
  datatype : int;
  universe : int;
  motive : term;
  branches : expected list;
}

val split : expected -> split
(** Prepare a datatype split for a function's next argument. Branch cursors live
    under that argument and carry their full constructor and hypothesis types.
    The quoted motive preserves outer binders without source-level substitution. *)

val define_prepared : expected -> body:term -> int
(** Only a root expected type can publish a checked global. *)

val check : t -> type_:term -> term -> unit
val infer : t -> term -> term
val normalize : t -> type_:term -> term -> term
val global_type : t -> int -> term
val definition : t -> int -> term
val error_message : error -> string
