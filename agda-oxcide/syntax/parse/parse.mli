(** Layout-aware concrete Agda syntax over a lossless token owner.

    Nodes keep inclusive token intervals instead of copied spellings. Operator
    applications stay raw sequences: mixfix parsing needs the names in scope and
    belongs to semantic resolution. Unsupported constructs raise [Error]; they
    are never skipped. *)

type visibility = Explicit | Implicit | Instance

type expr = private { first : int; last : int; form : form }
(** [first] and [last] are inclusive indices into the owning token array. *)

and form =
  | Ident  (** A possibly qualified name spanning the whole interval. *)
  | Literal
  | Question
  | Underscore
  | Raw_app of expr list  (** Two or more atoms awaiting operator resolution. *)
  | Paren of expr
  | Braces of expr
  | Double_braces of expr
  | Named of int * expr  (** [{name = e}] inside braces. *)
  | Lambda of binding list * expr
  | Absurd_lambda of visibility
  | Ext_lambda of lam_clause list
  | Pi of binding list * expr
  | Arrow of expr * expr
  | Let of declaration list * expr
  | Dot of expr
  | As of int * expr
  | Absurd
  | Record_expr of (int * expr) list
  | Ellipsis

and binding = private {
  visibility : visibility;
  names : int list;
  type_ : expr option;
  irrelevant : bool;  (** Written with a leading dot: [.(x : A)]. *)
}

and lam_clause = private { patterns : expr list; body : expr option }
and declaration = private { token : int; decl : decl }

and decl =
  | Signature of {
      names : int list;
      type_ : expr;
      irrelevant : bool;
      visibility : visibility;
    }
  | Clause of clause
  | Data of {
      name : int;
      params : binding list;
      signature : expr option;
      constructors : declaration list option;
    }
  | Record of {
      name : int;
      params : binding list;
      signature : expr option;
      body : declaration list option;
    }
  | Record_constructor of int
  | Record_directive of int
  | Fixity of { associativity : associativity; level : float; names : int list }
  | Import of {
      opened : bool;
      name : expr;
      arguments : expr list;
      alias : int option;
      directive : directive;
    }
  | Open of { name : expr; arguments : expr list; directive : directive }
  | Module of {
      name : expr option;
      params : binding list;
      body : declaration list;
    }
  | Module_alias of {
      opened : bool;
      name : int;
      params : binding list;
      target : expr;
      directive : directive;
    }
  | Block of block * declaration list
  | Pragma
  | Pattern_synonym of { name : int; parameters : int list; body : expr }

and associativity = Left | Right | Non

and block =
  | Private
  | Abstract
  | Instance_block
  | Mutual
  | Postulate
  | Variable
  | Field
  | Opaque

and clause = private {
  lhs : expr;
  with_patterns : expr list;
  rewrites : expr list;
  withs : with_expr list;
  rhs : expr option;
  where_ : declaration list option;
}

and with_expr = private { expression : expr; binder : int option }

and directive = private {
  using : item list option;
  hiding : item list;
  renaming : rename list;
  public : bool;
}

and item = private { module_ : bool; name : int }
and rename = private { from : item; to_ : int }

type t
type diagnostic = { token : int; message : string }

exception Error of diagnostic
exception Resource_exhausted

val parse : ?max_depth:int -> ?max_nodes:int -> Lex.t -> t
(** Parse a whole file. Layout follows the column of the first token after a
    layout keyword: a later line at that column starts a sibling item and a
    shallower line closes the block. Defaults bound nesting to 1024 and nodes to
    16M; exceeding either raises [Resource_exhausted]. *)

val tokens : t -> Lex.t

val header : t -> (expr * binding list) option
(** The top-level module name and telescope, when the file declares one. *)

val preamble : t -> declaration list
(** Pragmas and imports written before the module header. They are in scope of
    the header's telescope. Empty when the file has no header. *)

val declarations : t -> declaration list
(** The module's declarations, after the header when there is one. *)

val name_text : Lex.t -> expr -> string
(** Copy the exact source spelling of a node's token interval. *)
