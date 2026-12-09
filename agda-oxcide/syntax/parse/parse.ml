type visibility = Explicit | Implicit | Instance

type expr = { first : int; last : int; form : form }

and form =
  | Ident
  | Literal
  | Question
  | Underscore
  | Raw_app of expr list
  | Paren of expr
  | Braces of expr
  | Double_braces of expr
  | Named of int * expr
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

and binding = {
  visibility : visibility;
  names : int list;
  type_ : expr option;
  irrelevant : bool;
}

and lam_clause = { patterns : expr list; body : expr option }
and declaration = { token : int; decl : decl }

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

and clause = {
  lhs : expr;
  with_patterns : expr list;
  rewrites : expr list;
  withs : with_expr list;
  rhs : expr option;
  where_ : declaration list option;
}

and with_expr = { expression : expr; binder : int option }

and directive = {
  using : item list option;
  hiding : item list;
  renaming : rename list;
  public : bool;
}

and item = { module_ : bool; name : int }
and rename = { from : item; to_ : int }

type t = {
  tokens : Lex.t;
  preamble : declaration list;
  header : (expr * binding list) option;
  declarations : declaration list;
}

type diagnostic = { token : int; message : string }

exception Error of diagnostic
exception Resource_exhausted

type cursor = {
  tokens : Lex.t;
  significant : int array;
  line_start : Bytes.t;
  count : int;
  mutable position : int;
  mutable indent : int;
  mutable item : int;
  mutable nodes : int;
  mutable depth : int;
  max_nodes : int;
  max_depth : int;
}

let tokens (file : t) = file.tokens
let header file = file.header
let preamble file = file.preamble
let declarations file = file.declarations

let token_at cursor position =
  if position < cursor.count then cursor.significant.(position)
  else Lex.count cursor.tokens

let raw_kind cursor position =
  if position < cursor.count then
    (Lex.token cursor.tokens cursor.significant.(position)).#kind
  else Lex.End

let column_at cursor position =
  (Lex.token cursor.tokens (token_at cursor position)).#column

let begins_line cursor position =
  position < cursor.count && Bytes.get cursor.line_start position = '\001'

let visible cursor position =
  position < cursor.count
  && (position = cursor.item
     || not
          (begins_line cursor position
          && column_at cursor position <= cursor.indent))

let kind cursor =
  if visible cursor cursor.position then raw_kind cursor cursor.position
  else Lex.End

let fail_at token message = raise (Error { token; message })
let fail cursor message = fail_at (token_at cursor cursor.position) message
let unsupported cursor feature = fail cursor ("unsupported syntax: " ^ feature)

let take cursor =
  let token = token_at cursor cursor.position in
  cursor.position <- cursor.position + 1;
  token

let matches cursor position text =
  position < cursor.count
  && Lex.matches cursor.tokens cursor.significant.(position) text

let word cursor text =
  visible cursor cursor.position && matches cursor cursor.position text

let keyword cursor text = kind cursor = Lex.Keyword && word cursor text

let accept cursor expected =
  if kind cursor = expected then (
    ignore (take cursor);
    true)
  else false

let expect cursor expected =
  if not (accept cursor expected) then
    fail cursor ("expected " ^ Lex.kind_name expected)

let expect_word cursor text =
  if word cursor text then ignore (take cursor)
  else fail cursor ("expected " ^ text)

let adjacent cursor position =
  position + 1 < cursor.count
  && cursor.significant.(position + 1) = cursor.significant.(position) + 1

let spend cursor =
  if cursor.nodes >= cursor.max_nodes then raise Resource_exhausted;
  cursor.nodes <- cursor.nodes + 1

let node cursor first form =
  spend cursor;
  { first; last = token_at cursor (cursor.position - 1); form }

let enter cursor =
  if cursor.depth >= cursor.max_depth then raise Resource_exhausted;
  cursor.depth <- cursor.depth + 1

let leave cursor = cursor.depth <- cursor.depth - 1

(* A layout block starts at the column of the token after its keyword. A later
   line at the same column starts another item; a shallower line closes it. *)
let block cursor parse_item =
  let indent = cursor.indent in
  let item = cursor.item in
  let items = ref [] in
  let position = cursor.position in
  let closes () =
    match raw_kind cursor cursor.position with
    | Lex.End | Lex.Right_paren | Lex.Right_brace -> true
    | Lex.Keyword -> matches cursor cursor.position "in"
    | _ -> false
  in
  if
    position < cursor.count
    && (column_at cursor position > indent || not (begins_line cursor position))
    && visible cursor position
    && not (closes ())
  then (
    let column = column_at cursor position in
    cursor.indent <- column;
    let running = ref true in
    while !running do
      cursor.item <- cursor.position;
      items := parse_item cursor :: !items;
      if
        cursor.position < cursor.count
        && raw_kind cursor cursor.position = Lex.Semicolon
        && visible cursor cursor.position
      then (
        ignore (take cursor);
        if
          closes ()
          || begins_line cursor cursor.position
             && column_at cursor cursor.position < column
        then running := false)
      else if
        cursor.position < cursor.count
        && begins_line cursor cursor.position
        && column_at cursor cursor.position = column
        && not (closes ())
      then ()
      else running := false
    done);
  cursor.indent <- indent;
  cursor.item <- item;
  List.rev !items

let starts_atom cursor =
  match kind cursor with
  | Lex.Name | Lex.Underscore | Lex.Hole | Lex.Decimal | Lex.String
  | Lex.Character | Lex.Left_paren | Lex.Left_brace | Lex.Dot ->
      true
  | Lex.Keyword -> word cursor "record"
  | _ -> false

let starts_tail cursor =
  match kind cursor with
  | Lex.Lambda | Lex.Forall -> true
  | Lex.Keyword -> word cursor "let"
  | _ -> false

let binder_name cursor =
  match kind cursor with
  | Lex.Name | Lex.Underscore -> take cursor
  | _ -> fail cursor "expected a binder name"

(* [(x y : A)], [{x : A}], and [{{x : A}}] can only begin a telescope. *)
let at_typed_binding cursor =
  let scan position =
    let current = ref position in
    while
      match raw_kind cursor !current with
      | Lex.Name | Lex.Underscore -> true
      | _ -> false
    do
      incr current
    done;
    !current > position && raw_kind cursor !current = Lex.Colon
  in
  let after position =
    match raw_kind cursor position with
    | Lex.Left_paren -> scan (position + 1)
    | Lex.Left_brace ->
        if
          raw_kind cursor (position + 1) = Lex.Left_brace
          && adjacent cursor position
        then scan (position + 2)
        else scan (position + 1)
    | _ -> false
  in
  match kind cursor with
  | Lex.Dot -> adjacent cursor cursor.position && after (cursor.position + 1)
  | Lex.Left_paren | Lex.Left_brace -> after cursor.position
  | _ -> false

let qualified_name cursor =
  let first = take cursor in
  while
    raw_kind cursor cursor.position = Lex.Dot
    && adjacent cursor (cursor.position - 1)
    && adjacent cursor cursor.position
    &&
    match raw_kind cursor (cursor.position + 1) with
    | Lex.Name -> true
    | _ -> false
  do
    cursor.position <- cursor.position + 2
  done;
  node cursor first Ident

let rec expression cursor =
  enter cursor;
  let result =
    match kind cursor with
    | Lex.Lambda -> lambda cursor
    | Lex.Forall -> forall cursor
    | Lex.Keyword when word cursor "let" -> let_in cursor
    | Lex.Keyword when word cursor "do" -> unsupported cursor "do notation"
    | _ ->
        if at_typed_binding cursor then (
          let first = token_at cursor cursor.position in
          let bindings = telescope cursor in
          expect cursor Lex.Arrow;
          let body = expression cursor in
          node cursor first (Pi (bindings, body)))
        else
          let left = application cursor in
          if kind cursor = Lex.Arrow then (
            ignore (take cursor);
            let right = expression cursor in
            node cursor left.first (Arrow (left, right)))
          else left
  in
  leave cursor;
  result

and telescope cursor =
  let bindings = ref [] in
  while at_typed_binding cursor do
    bindings := typed_binding cursor :: !bindings
  done;
  List.rev !bindings

and typed_binding cursor =
  let irrelevant = accept cursor Lex.Dot in
  let visibility =
    match kind cursor with
    | Lex.Left_paren ->
        ignore (take cursor);
        Explicit
    | Lex.Left_brace ->
        ignore (take cursor);
        if kind cursor = Lex.Left_brace then (
          ignore (take cursor);
          Instance)
        else Implicit
    | _ -> fail cursor "expected a binding"
  in
  let names = ref [] in
  while kind cursor <> Lex.Colon do
    names := binder_name cursor :: !names
  done;
  ignore (take cursor);
  let type_ = expression cursor in
  (match visibility with
  | Explicit -> expect cursor Lex.Right_paren
  | Implicit -> expect cursor Lex.Right_brace
  | Instance ->
      expect cursor Lex.Right_brace;
      expect cursor Lex.Right_brace);
  { visibility; names = List.rev !names; type_ = Some type_; irrelevant }

(* Binders after a lambda or quantifier: names, hidden names, typed groups. *)
and binders cursor =
  let bindings = ref [] in
  let running = ref true in
  while !running do
    if at_typed_binding cursor then
      bindings := typed_binding cursor :: !bindings
    else
      match kind cursor with
      | Lex.Name | Lex.Underscore ->
          bindings :=
            {
              visibility = Explicit;
              names = [ take cursor ];
              type_ = None;
              irrelevant = false;
            }
            :: !bindings
      | Lex.Left_brace ->
          ignore (take cursor);
          let visibility =
            if kind cursor = Lex.Left_brace then (
              ignore (take cursor);
              Instance)
            else Implicit
          in
          let names = ref [] in
          while kind cursor <> Lex.Right_brace do
            names := binder_name cursor :: !names
          done;
          ignore (take cursor);
          if visibility = Instance then expect cursor Lex.Right_brace;
          if !names = [] then fail cursor "expected a hidden binder name";
          List.iter
            (fun name ->
              bindings :=
                {
                  visibility;
                  names = [ name ];
                  type_ = None;
                  irrelevant = false;
                }
                :: !bindings)
            (List.rev !names)
      | Lex.Left_paren -> unsupported cursor "pattern-matching binder"
      | _ -> running := false
  done;
  List.rev !bindings

and forall cursor =
  let first = take cursor in
  let bindings = binders cursor in
  if bindings = [] then fail cursor "a quantifier needs a binder";
  expect cursor Lex.Arrow;
  let body = expression cursor in
  node cursor first (Pi (bindings, body))

and extended_lambda_follows cursor =
  (* After [λ], a brace group containing a top-level arrow or an absurd
     pattern is a clause block; otherwise it is a hidden binder. *)
  let depth = ref 0 in
  let position = ref (cursor.position + 1) in
  let found = ref false in
  let running = ref true in
  if
    raw_kind cursor !position = Lex.Left_paren
    && raw_kind cursor (!position + 1) = Lex.Right_paren
  then found := true;
  while !running && not !found do
    (match raw_kind cursor !position with
    | Lex.End -> running := false
    | Lex.Left_paren | Lex.Left_brace -> incr depth
    | Lex.Right_paren -> decr depth
    | Lex.Right_brace -> if !depth = 0 then running := false else decr depth
    | Lex.Arrow -> if !depth = 0 then found := true
    | _ -> ());
    incr position
  done;
  !found

and lambda_clause cursor ~closing =
  let patterns = ref [] in
  while starts_atom cursor do
    patterns := atom cursor :: !patterns
  done;
  if !patterns = [] then fail cursor "expected a lambda clause pattern";
  let body =
    if accept cursor Lex.Arrow then Some (expression cursor)
    else if
      kind cursor = closing
      || kind cursor = Lex.Semicolon
      || kind cursor = Lex.End
    then None
    else fail cursor "expected a lambda clause arrow"
  in
  { patterns = List.rev !patterns; body }

and lambda cursor =
  let first = take cursor in
  if kind cursor = Lex.Left_brace && extended_lambda_follows cursor then (
    ignore (take cursor);
    let clauses = ref [ lambda_clause cursor ~closing:Lex.Right_brace ] in
    while accept cursor Lex.Semicolon do
      clauses := lambda_clause cursor ~closing:Lex.Right_brace :: !clauses
    done;
    expect cursor Lex.Right_brace;
    node cursor first (Ext_lambda (List.rev !clauses)))
  else if keyword cursor "where" then (
    ignore (take cursor);
    let clauses = block cursor (lambda_clause ~closing:Lex.End) in
    if clauses = [] then fail cursor "expected lambda clauses";
    node cursor first (Ext_lambda clauses))
  else if
    kind cursor = Lex.Left_paren
    && raw_kind cursor (cursor.position + 1) = Lex.Right_paren
  then (
    ignore (take cursor);
    ignore (take cursor);
    node cursor first (Absurd_lambda Explicit))
  else if
    kind cursor = Lex.Left_brace
    && raw_kind cursor (cursor.position + 1) = Lex.Right_brace
  then (
    ignore (take cursor);
    ignore (take cursor);
    node cursor first (Absurd_lambda Implicit))
  else
    let bindings = binders cursor in
    if bindings = [] then fail cursor "a lambda needs a binder";
    expect cursor Lex.Arrow;
    let body = expression cursor in
    node cursor first (Lambda (bindings, body))

and let_in cursor =
  let first = take cursor in
  let declarations = block cursor declaration in
  if not (keyword cursor "in") then fail cursor "expected in";
  ignore (take cursor);
  let body = expression cursor in
  node cursor first (Let (declarations, body))

and application cursor =
  if starts_tail cursor then expression cursor
  else if not (starts_atom cursor) then fail cursor "expected an expression"
  else
    let first = atom cursor in
    if not (starts_atom cursor || starts_tail cursor) then first
    else
      let atoms = ref [ first ] in
      let running = ref true in
      while !running do
        if starts_atom cursor then atoms := atom cursor :: !atoms
        else if starts_tail cursor then (
          atoms := expression cursor :: !atoms;
          running := false)
        else running := false
      done;
      node cursor first.first (Raw_app (List.rev !atoms))

and atom cursor =
  enter cursor;
  let first = token_at cursor cursor.position in
  let result =
    match kind cursor with
    | Lex.Name ->
        let name = qualified_name cursor in
        if kind cursor = Lex.At && name.first = name.last then (
          ignore (take cursor);
          let pattern = atom cursor in
          node cursor first (As (name.first, pattern)))
        else name
    | Lex.Underscore ->
        ignore (take cursor);
        node cursor first Underscore
    | Lex.Hole ->
        ignore (take cursor);
        node cursor first Question
    | Lex.Decimal | Lex.String | Lex.Character ->
        ignore (take cursor);
        if
          raw_kind cursor cursor.position = Lex.Dot
          && adjacent cursor (cursor.position - 1)
          && raw_kind cursor (cursor.position + 1) = Lex.Decimal
          && adjacent cursor cursor.position
        then unsupported cursor "floating-point literal";
        node cursor first Literal
    | Lex.Left_paren ->
        ignore (take cursor);
        if accept cursor Lex.Right_paren then node cursor first Absurd
        else
          let inner = expression cursor in
          expect cursor Lex.Right_paren;
          node cursor first (Paren inner)
    | Lex.Left_brace ->
        ignore (take cursor);
        if kind cursor = Lex.Left_brace && adjacent cursor (cursor.position - 1)
        then (
          ignore (take cursor);
          let inner = braced cursor in
          expect cursor Lex.Right_brace;
          expect cursor Lex.Right_brace;
          node cursor first (Double_braces inner))
        else if accept cursor Lex.Right_brace then
          let absurd = { first; last = first; form = Absurd } in
          node cursor first (Braces absurd)
        else
          let inner = braced cursor in
          expect cursor Lex.Right_brace;
          node cursor first (Braces inner)
    | Lex.Dot ->
        if
          raw_kind cursor (cursor.position + 1) = Lex.Dot
          && raw_kind cursor (cursor.position + 2) = Lex.Dot
          && adjacent cursor cursor.position
          && adjacent cursor (cursor.position + 1)
        then (
          cursor.position <- cursor.position + 3;
          node cursor first Ellipsis)
        else (
          ignore (take cursor);
          if not (starts_atom cursor) then fail cursor "expected a dotted term";
          let inner = atom cursor in
          node cursor first (Dot inner))
    | Lex.Keyword when word cursor "record" ->
        ignore (take cursor);
        if kind cursor <> Lex.Left_brace then
          unsupported cursor "record update expression";
        ignore (take cursor);
        let fields = ref [] in
        while kind cursor <> Lex.Right_brace do
          let name =
            if kind cursor = Lex.Name then take cursor
            else fail cursor "expected a record field name"
          in
          expect cursor Lex.Equals;
          let value = expression cursor in
          fields := (name, value) :: !fields;
          if kind cursor <> Lex.Right_brace then expect cursor Lex.Semicolon
        done;
        ignore (take cursor);
        node cursor first (Record_expr (List.rev !fields))
    | _ -> fail cursor "expected an expression"
  in
  leave cursor;
  result

and braced cursor =
  let first = token_at cursor cursor.position in
  let inner = expression cursor in
  if kind cursor = Lex.Equals then
    match inner.form with
    | Ident when inner.first = inner.last ->
        ignore (take cursor);
        let value = expression cursor in
        node cursor first (Named (inner.first, value))
    | _ -> fail cursor "expected a named argument"
  else inner

and name cursor =
  match kind cursor with
  | Lex.Name -> take cursor
  | _ -> fail cursor "expected a name"

and parameters cursor =
  (* Declaration telescopes also allow bare and hidden untyped names. *)
  binders cursor

and import_item cursor =
  let module_ =
    if keyword cursor "module" then (
      ignore (take cursor);
      true)
    else false
  in
  { module_; name = name cursor }

and import_items cursor =
  expect cursor Lex.Left_paren;
  let items = ref [] in
  while kind cursor <> Lex.Right_paren do
    items := import_item cursor :: !items;
    if kind cursor <> Lex.Right_paren then expect cursor Lex.Semicolon
  done;
  ignore (take cursor);
  List.rev !items

and directive cursor =
  let using = ref None in
  let hiding = ref [] in
  let renaming = ref [] in
  let public = ref false in
  let running = ref true in
  while !running do
    if keyword cursor "using" then (
      ignore (take cursor);
      using := Some (Option.value !using ~default:[] @ import_items cursor))
    else if keyword cursor "hiding" then (
      ignore (take cursor);
      hiding := !hiding @ import_items cursor)
    else if keyword cursor "renaming" then (
      ignore (take cursor);
      expect cursor Lex.Left_paren;
      while kind cursor <> Lex.Right_paren do
        let from = import_item cursor in
        expect_word cursor "to";
        if kind cursor = Lex.Keyword then
          unsupported cursor "fixity in a renaming directive";
        let to_ = name cursor in
        renaming := { from; to_ } :: !renaming;
        if kind cursor <> Lex.Right_paren then expect cursor Lex.Semicolon
      done;
      ignore (take cursor))
    else if keyword cursor "public" then (
      ignore (take cursor);
      public := true)
    else running := false
  done;
  {
    using = !using;
    hiding = !hiding;
    renaming = List.rev !renaming;
    public = !public;
  }

and module_arguments cursor =
  let arguments = ref [] in
  while starts_atom cursor && not (word cursor "as") do
    arguments := atom cursor :: !arguments
  done;
  List.rev !arguments

and signatures cursor = block cursor declaration

and data cursor first =
  ignore (take cursor);
  let name = name cursor in
  let params = parameters cursor in
  let signature =
    if accept cursor Lex.Colon then Some (expression cursor) else None
  in
  let constructors =
    if keyword cursor "where" then (
      ignore (take cursor);
      Some (signatures cursor))
    else None
  in
  if signature = None && constructors = None then
    fail cursor "expected a datatype signature or definition";
  { token = first; decl = Data { name; params; signature; constructors } }

and record cursor first =
  ignore (take cursor);
  let name = name cursor in
  let params = parameters cursor in
  let signature =
    if accept cursor Lex.Colon then Some (expression cursor) else None
  in
  let body =
    if keyword cursor "where" then (
      ignore (take cursor);
      Some (block cursor declaration))
    else None
  in
  if signature = None && body = None then
    fail cursor "expected a record signature or definition";
  { token = first; decl = Record { name; params; signature; body } }

and module_ cursor first ~opened =
  ignore (take cursor);
  let name =
    match kind cursor with
    | Lex.Underscore ->
        ignore (take cursor);
        None
    | Lex.Name -> Some (qualified_name cursor)
    | _ -> fail cursor "expected a module name"
  in
  let params = parameters cursor in
  if accept cursor Lex.Equals then
    let name =
      match name with
      | Some name when name.first = name.last -> name.first
      | _ -> fail cursor "a module alias needs an unqualified name"
    in
    let target = application cursor in
    let directive = directive cursor in
    {
      token = first;
      decl = Module_alias { opened; name; params; target; directive };
    }
  else (
    if opened then fail cursor "expected a module application";
    if not (keyword cursor "where") then fail cursor "expected module where";
    ignore (take cursor);
    let body = block cursor declaration in
    { token = first; decl = Module { name; params; body } })

and fixity cursor first associativity =
  ignore (take cursor);
  let level =
    match kind cursor with
    | Lex.Decimal | Lex.Name -> (
        let text = Lex.text cursor.tokens (take cursor) in
        let text =
          if
            raw_kind cursor cursor.position = Lex.Dot
            && adjacent cursor (cursor.position - 1)
            && raw_kind cursor (cursor.position + 1) = Lex.Decimal
            && adjacent cursor cursor.position
          then (
            ignore (take cursor);
            text ^ "." ^ Lex.text cursor.tokens (take cursor))
          else text
        in
        match float_of_string_opt text with
        | Some level when Float.is_finite level -> level
        | _ -> fail_at first "invalid fixity level")
    | _ -> fail cursor "expected a fixity level"
  in
  let names = ref [] in
  while kind cursor = Lex.Name do
    names := take cursor :: !names
  done;
  if !names = [] then fail cursor "expected an operator name";
  {
    token = first;
    decl = Fixity { associativity; level; names = List.rev !names };
  }

and clause_or_signature cursor first =
  let lhs = application cursor in
  if kind cursor = Lex.Colon then (
    ignore (take cursor);
    (* A dotted name declares an irrelevant field or definition. *)
    let irrelevant = ref false in
    let visibility = ref Explicit in
    let rec declared (atom : expr) =
      match atom.form with
      | Ident when atom.first = atom.last -> [ atom.first ]
      | Underscore -> [ atom.first ]
      | Dot { form = Ident; first; last } when first = last ->
          irrelevant := true;
          [ first ]
      (* [{x y} : A] and [{{x}} : A] declare hidden and instance fields. *)
      | Braces inner ->
          visibility := Implicit;
          hidden inner
      | Double_braces inner ->
          visibility := Instance;
          hidden inner
      | _ -> fail_at atom.first "expected a declared name"
    and hidden (inner : expr) =
      match inner.form with
      | Raw_app atoms -> List.concat_map declared atoms
      | _ -> declared inner
    in
    let names =
      match lhs.form with
      | Raw_app atoms -> List.concat_map declared atoms
      | _ -> declared lhs
    in
    let type_ = expression cursor in
    {
      token = first;
      decl =
        Signature
          { names; type_; irrelevant = !irrelevant; visibility = !visibility };
    })
  else
    let with_patterns = ref [] in
    while accept cursor Lex.Bar do
      with_patterns := application cursor :: !with_patterns
    done;
    let rewrites = ref [] in
    if keyword cursor "rewrite" then (
      ignore (take cursor);
      rewrites := [ expression cursor ];
      while accept cursor Lex.Bar do
        rewrites := expression cursor :: !rewrites
      done);
    let withs = ref [] in
    if keyword cursor "with" then (
      ignore (take cursor);
      let with_expression () =
        let expression = expression cursor in
        let binder =
          if keyword cursor "in" then (
            ignore (take cursor);
            Some (name cursor))
          else None
        in
        { expression; binder }
      in
      withs := [ with_expression () ];
      while accept cursor Lex.Bar do
        withs := with_expression () :: !withs
      done);
    let rhs =
      if accept cursor Lex.Equals then Some (expression cursor) else None
    in
    let where_ =
      if keyword cursor "where" then (
        ignore (take cursor);
        Some (block cursor declaration))
      else None
    in
    if keyword cursor "module" then unsupported cursor "named where module";
    {
      token = first;
      decl =
        Clause
          {
            lhs;
            with_patterns = List.rev !with_patterns;
            rewrites = List.rev !rewrites;
            withs = List.rev !withs;
            rhs;
            where_;
          };
    }

and declaration cursor =
  enter cursor;
  spend cursor;
  let first = token_at cursor cursor.position in
  let block_of kind =
    ignore (take cursor);
    { token = first; decl = Block (kind, block cursor declaration) }
  in
  let result =
    match kind cursor with
    | Lex.Pragma ->
        ignore (take cursor);
        { token = first; decl = Pragma }
    | Lex.Keyword ->
        if word cursor "data" then data cursor first
        else if word cursor "record" then record cursor first
        else if word cursor "module" then module_ cursor first ~opened:false
        else if word cursor "open" then (
          ignore (take cursor);
          if keyword cursor "import" then import cursor first ~opened:true
          else if keyword cursor "module" then module_ cursor first ~opened:true
          else
            let name =
              if kind cursor = Lex.Name then qualified_name cursor
              else fail cursor "expected a module name"
            in
            let arguments = module_arguments cursor in
            let directive = directive cursor in
            { token = first; decl = Open { name; arguments; directive } })
        else if word cursor "import" then import cursor first ~opened:false
        else if word cursor "infix" then fixity cursor first Non
        else if word cursor "infixl" then fixity cursor first Left
        else if word cursor "infixr" then fixity cursor first Right
        else if word cursor "postulate" then block_of Postulate
        else if word cursor "private" then block_of Private
        else if word cursor "abstract" then block_of Abstract
        else if word cursor "instance" then block_of Instance_block
        else if word cursor "mutual" then block_of Mutual
        else if word cursor "variable" then block_of Variable
        else if word cursor "field" then block_of Field
        else if word cursor "opaque" then block_of Opaque
        else if word cursor "constructor" then (
          ignore (take cursor);
          { token = first; decl = Record_constructor (name cursor) })
        else if
          word cursor "inductive" || word cursor "coinductive"
          || word cursor "eta-equality"
          || word cursor "no-eta-equality"
        then { token = first; decl = Record_directive (take cursor) }
        else if word cursor "pattern" then (
          ignore (take cursor);
          if kind cursor = Lex.End then
            { token = first; decl = Record_directive first }
          else
            let name = name cursor in
            let parameters = ref [] in
            while kind cursor = Lex.Name do
              parameters := take cursor :: !parameters
            done;
            expect cursor Lex.Equals;
            let body = expression cursor in
            {
              token = first;
              decl =
                Pattern_synonym
                  { name; parameters = List.rev !parameters; body };
            })
        else unsupported cursor ("declaration " ^ Lex.text cursor.tokens first)
    | Lex.End -> fail cursor "expected a declaration"
    | _ -> clause_or_signature cursor first
  in
  if
    kind cursor <> Lex.End
    && kind cursor <> Lex.Semicolon
    && raw_kind cursor cursor.position <> Lex.Right_brace
    && raw_kind cursor cursor.position <> Lex.Right_paren
    && not (matches cursor cursor.position "in")
  then fail cursor "unexpected token after a declaration";
  leave cursor;
  result

and import cursor first ~opened =
  ignore (take cursor);
  let name =
    if kind cursor = Lex.Name then qualified_name cursor
    else fail cursor "expected a module name"
  in
  let arguments = module_arguments cursor in
  let alias =
    if word cursor "as" then (
      ignore (take cursor);
      match kind cursor with
      | Lex.Name -> Some (take cursor)
      | Lex.Underscore ->
          ignore (take cursor);
          None
      | _ -> fail cursor "expected a module alias")
    else None
  in
  let directive = directive cursor in
  { token = first; decl = Import { opened; name; arguments; alias; directive } }

let cursor_of ?(max_depth = 1024) ?(max_nodes = 16_000_000) tokens =
  if max_depth < 0 || max_nodes < 0 then
    invalid_arg "Parse.parse: negative limit";
  let total = Lex.count tokens in
  let count = ref 0 in
  for index = 0 to total - 1 do
    if not (Lex.is_trivia (Lex.token tokens index).#kind) then incr count
  done;
  let significant = Array.make !count 0 in
  let line_start = Bytes.make !count '\000' in
  let position = ref 0 in
  let line = ref 0 in
  for index = 0 to total - 1 do
    let token = Lex.token tokens index in
    if not (Lex.is_trivia token.#kind) then (
      significant.(!position) <- index;
      if token.#line <> !line then (
        Bytes.set line_start !position '\001';
        line := token.#line);
      incr position)
  done;
  {
    tokens;
    significant;
    line_start;
    count = !count;
    position = 0;
    indent = 0;
    item = -1;
    nodes = 0;
    depth = 0;
    max_nodes;
    max_depth;
  }

let parse ?max_depth ?max_nodes tokens =
  if Lex.has_errors tokens then
    raise (Error { token = 0; message = "source contains lexical errors" });
  let cursor = cursor_of ?max_depth ?max_nodes tokens in
  let leading = ref [] in
  (* Option pragmas and imports may precede the top-level module header. *)
  let header_follows () =
    raw_kind cursor cursor.position = Lex.Keyword
    && matches cursor cursor.position "module"
    &&
    let position = ref (cursor.position + 1) in
    let depth = ref 0 in
    let result = ref None in
    while !result = None do
      (match raw_kind cursor !position with
      | Lex.End -> result := Some false
      | Lex.Equals when !depth = 0 -> result := Some false
      | Lex.Left_paren | Lex.Left_brace -> incr depth
      | Lex.Right_paren | Lex.Right_brace -> decr depth
      | Lex.Keyword when !depth = 0 && matches cursor !position "where" ->
          result := Some true
      | _ -> ());
      incr position
    done;
    !result = Some true
  in
  let running = ref true in
  while !running do
    if cursor.position >= cursor.count || header_follows () then
      running := false
    else
      let leads =
        match raw_kind cursor cursor.position with
        | Lex.Pragma -> true
        | Lex.Keyword ->
            matches cursor cursor.position "open"
            || matches cursor cursor.position "import"
        | _ -> false
      in
      if leads then (
        cursor.indent <- column_at cursor cursor.position;
        cursor.item <- cursor.position;
        leading := declaration cursor :: !leading;
        cursor.indent <- 0;
        cursor.item <- -1)
      else running := false
  done;
  let file =
    if cursor.position < cursor.count && header_follows () then (
      cursor.item <- cursor.position;
      ignore (take cursor);
      let name =
        match raw_kind cursor cursor.position with
        | Lex.Name -> qualified_name cursor
        | Lex.Underscore ->
            let first = take cursor in
            { first; last = first; form = Underscore }
        | _ -> fail cursor "expected a module name"
      in
      cursor.item <- -1;
      cursor.indent <- 0;
      let params = parameters cursor in
      expect_word cursor "where";
      let body = block cursor declaration in
      {
        tokens;
        preamble = List.rev !leading;
        header = Some (name, params);
        declarations = body;
      })
    else
      let body =
        if cursor.position < cursor.count then block cursor declaration else []
      in
      {
        tokens;
        preamble = [];
        header = None;
        declarations = List.rev_append !leading body;
      }
  in
  if cursor.position < cursor.count then
    fail cursor "unexpected token after the module";
  file

let name_text tokens (expr : expr) =
  let first = Lex.token tokens expr.first in
  let last = Lex.token tokens expr.last in
  String.sub
    (Source.bytes (Lex.source tokens))
    first.#start
    (last.#start + last.#length - first.#start)
