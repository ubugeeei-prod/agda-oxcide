@@ portable

(** Immutable, lossless green nodes with lazy red views and structural queries.
    Stores are single-owner, bounded interning caches, not global registries. *)
type kind = Root | Group | Text | Space | Comment | Delimiter | Error

(** {1 Green nodes}

    A green node records a kind and a byte width but no position, so equal
    subtrees built through one store are shared. *)

type store
type green

val create_store : capacity:int -> store
(** Intern at most [capacity] nodes. Nodes built past the capacity are still
    returned but not shared. *)

val cached_nodes : store -> int
(** The number of nodes the store currently interns. *)

val token : store -> kind -> Source.t -> start:int -> length:int -> green
(** A leaf over a nonempty byte range of the source. The bytes stay in the
    source; the leaf records only the range. *)

val node : store -> kind -> green array -> green
(** A node over children built through the same store. The array is copied. *)

val width : green -> int
(** The number of source bytes the node covers. *)

val same : green -> green -> bool
(** Physical identity. Within its capacity, a store returns the same node for
    structurally equal tokens and nodes. *)

val iter_tokens : (Source.t -> int -> int -> unit) -> green -> unit
(** Visit source slices in order without copying their bytes. *)

val to_string : green -> string
(** The concatenated spelling of every leaf. *)

(** {1 Red views}

    A red view places a green node at a byte offset below a parent view. Views
    are created on demand while navigating. *)

type red

val root : green -> red
val green : red -> green
val kind : red -> kind

val offset : red -> int
(** The byte offset of the first covered byte. *)

val end_offset : red -> int
(** The byte offset just past the last covered byte. *)

val parent : red -> red option
val child_count : red -> int

val child : red -> int -> red option
(** The child at an index, or [None] for a leaf or an index out of range. *)

val token_text : red -> string option
(** A copy of a leaf's spelling, or [None] for an interior node. *)

(** Traversals keep their scratch space on an explicit stack bounded by the
    depth of the tree, never on the native call stack. *)
module Query : sig
  type predicate = red -> bool

  val kind_is : kind -> predicate

  val within : start:int -> length:int -> predicate
  (** The view covers no byte outside the range. *)

  val both : predicate -> predicate -> predicate

  val fold : ('a -> red -> 'a) -> 'a -> red -> 'a
  (** Visit a view and its descendants in source order, parents first. *)

  val find_first : predicate -> red -> red option
  (** The first view [fold] would visit that satisfies the predicate. *)

  val ancestors : ('a -> red -> 'a) -> 'a -> red -> 'a
  (** Visit the parents of a view, nearest first, excluding the view. *)

  val at_byte : int -> red -> red option
  (** Find the leaf owning a byte, using half-open intervals. EOF has no owner. *)
end
