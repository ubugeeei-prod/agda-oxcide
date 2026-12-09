@@ portable

(** Layout-aware concrete Agda syntax over a lossless token owner.

    Nodes keep inclusive token intervals instead of copied spellings. Operator
    applications stay raw sequences: mixfix parsing needs the names in scope and
    belongs to semantic resolution. Unsupported constructs raise [Error]; they
    are never skipped. *)

(** The concrete syntax, its accessors, and the parser's exceptions. *)
include module type of struct
  include Concrete
end

val parse : ?max_depth:int -> ?max_nodes:int -> Lex.t -> t
(** Parse a whole file. Layout follows the column of the first token after a
    layout keyword: a later line at that column starts a sibling item and a
    shallower line closes the block. Defaults bound nesting to 1024 and nodes to
    16M; exceeding either raises [Resource_exhausted]. *)
