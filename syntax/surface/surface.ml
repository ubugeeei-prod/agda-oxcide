type visibility = Explicit | Implicit
type binder = { name : int option; visibility : visibility }

type pattern =
  | Name_pattern of { name : int; visibility : visibility }
  | Apply_pattern of {
      name : int;
      visibility : visibility;
      arguments : pattern list;
      first : int;
      last : int;
    }

type expression = { tokens : Lexer.t; first : int; last : int; form : form }

and form =
  | Name of int
  | Goal
  | Group of expression
  | Function of binder * expression * expression
  | Lambda of binder * expression
  | Application of visibility * expression * expression

type clause = { parameters : pattern list; body : expression }

type definition = {
  name : int;
  signature : expression;
  parameters : pattern list;
  body : expression;
  additional_clauses : clause list;
}

type constructor = { name : int; signature : expression }

type datatype = {
  name : int;
  signature : expression;
  constructors : constructor list;
}

type declaration = Definition of definition | Datatype of datatype

type t = {
  tokens : Lexer.t;
  declarations : declaration list;
  tree : Tree.green Lazy.t;
  module_name : int list;
}

type diagnostic = { token : int; message : string }

exception Error of diagnostic
exception Resource_exhausted

type cursor = {
  tokens : Lexer.t;
  mutable position : int;
  mutable nodes : int;
  max_nodes : int;
  max_depth : int;
}

let tokens (file : t) = file.tokens
let declarations file = file.declarations
let tree file = Lazy.force file.tree
let module_name file = file.module_name

let peek cursor =
  while Lexer.is_trivia (Lexer.token cursor.tokens cursor.position).#kind do
    cursor.position <- cursor.position + 1
  done;
  Lexer.token cursor.tokens cursor.position

let fail cursor message =
  let _ = peek cursor in
  raise (Error { token = cursor.position; message })

let take cursor =
  let _ = peek cursor in
  let index = cursor.position in
  cursor.position <- index + 1;
  index

let accept cursor kind =
  if (peek cursor).#kind = kind then (
    ignore (take cursor);
    true)
  else false

let expect cursor kind =
  if not (accept cursor kind) then
    fail cursor ("expected " ^ Lexer.kind_name kind)

let word cursor text =
  let _ = peek cursor in
  Lexer.matches cursor.tokens cursor.position text

let spend cursor =
  if cursor.nodes = cursor.max_nodes then raise Resource_exhausted;
  cursor.nodes <- cursor.nodes + 1

let node cursor first last form =
  spend cursor;
  { tokens = cursor.tokens; first; last; form }

let pattern_visibility = function
  | Name_pattern { visibility; _ } | Apply_pattern { visibility; _ } ->
      visibility

let pattern_name = function
  | Name_pattern { name; _ } | Apply_pattern { name; _ } -> name

let rec pattern cursor depth visibility =
  if depth > cursor.max_depth then raise Resource_exhausted;
  spend cursor;
  match (peek cursor).#kind with
  | Lexer.Name | Lexer.Underscore ->
      Name_pattern { name = take cursor; visibility }
  | Lexer.Left_paren ->
      let first = take cursor in
      if
        (peek cursor).#kind <> Lexer.Name
        && (peek cursor).#kind <> Lexer.Underscore
      then fail cursor "expected a pattern name";
      let name = take cursor in
      let arguments = ref [] in
      while (peek cursor).#kind <> Lexer.Right_paren do
        arguments := parameter cursor (depth + 1) :: !arguments
      done;
      expect cursor Lexer.Right_paren;
      Apply_pattern
        {
          name;
          visibility;
          arguments = List.rev !arguments;
          first;
          last = cursor.position;
        }
  | _ -> fail cursor "expected a pattern"

and parameter cursor depth =
  if accept cursor Lexer.Left_brace then (
    let parameter = pattern cursor depth Implicit in
    expect cursor Lexer.Right_brace;
    parameter)
  else pattern cursor depth Explicit

let binder cursor visibility =
  match (peek cursor).#kind with
  | Lexer.Name -> { name = Some (take cursor); visibility }
  | Lexer.Underscore ->
      ignore (take cursor);
      { name = None; visibility }
  | _ -> fail cursor "expected a binder name"

let at_boundary cursor floor line =
  let token = peek cursor in
  token.#kind = Lexer.End
  ||
  match floor with
  | Some column -> token.#line > line && token.#column <= column
  | None -> false

let rec expression cursor depth floor line =
  if depth > cursor.max_depth then raise Resource_exhausted;
  if at_boundary cursor floor line then fail cursor "expected an expression";
  let left = application cursor (depth + 1) floor line in
  if (not (at_boundary cursor floor line)) && accept cursor Lexer.Arrow then
    let right = expression cursor (depth + 1) floor line in
    node cursor left.first right.last
      (Function ({ name = None; visibility = Explicit }, left, right))
  else left

and application cursor depth floor line =
  let result = ref (atom cursor depth floor line) in
  let running = ref true in
  while !running && not (at_boundary cursor floor line) do
    match (peek cursor).#kind with
    | Lexer.Name | Lexer.Left_paren | Lexer.Hole | Lexer.Underscore ->
        let argument = atom cursor (depth + 1) floor line in
        result :=
          node cursor !result.first argument.last
            (Application (Explicit, !result, argument))
    | Lexer.Left_brace ->
        ignore (take cursor);
        let argument = expression cursor (depth + 1) None line in
        expect cursor Lexer.Right_brace;
        result :=
          node cursor !result.first cursor.position
            (Application (Implicit, !result, argument))
    | _ -> running := false
  done;
  !result

and atom cursor depth floor line =
  if depth > cursor.max_depth then raise Resource_exhausted;
  let token = peek cursor in
  let first = cursor.position in
  match token.#kind with
  | Lexer.Name ->
      ignore (take cursor);
      node cursor first cursor.position (Name first)
  | Lexer.Hole | Lexer.Underscore ->
      ignore (take cursor);
      node cursor first cursor.position Goal
  | Lexer.Lambda ->
      ignore (take cursor);
      let binders = ref [] in
      while (peek cursor).#kind <> Lexer.Arrow do
        if at_boundary cursor floor line then
          fail cursor "expected a lambda body";
        let parameter =
          if accept cursor Lexer.Left_brace then (
            let parameter = binder cursor Implicit in
            expect cursor Lexer.Right_brace;
            parameter)
          else binder cursor Explicit
        in
        binders := parameter :: !binders
      done;
      if !binders = [] then fail cursor "a lambda needs a binder";
      ignore (take cursor);
      let body = expression cursor (depth + 1) floor line in
      List.fold_left
        (fun body parameter ->
          node cursor first body.last (Lambda (parameter, body)))
        body !binders
  | Lexer.Left_brace ->
      ignore (take cursor);
      let parameter = binder cursor Implicit in
      expect cursor Lexer.Colon;
      let domain = expression cursor (depth + 1) None line in
      expect cursor Lexer.Right_brace;
      expect cursor Lexer.Arrow;
      let codomain = expression cursor (depth + 1) floor line in
      node cursor first codomain.last (Function (parameter, domain, codomain))
  | Lexer.Left_paren ->
      ignore (take cursor);
      let after_open = cursor.position in
      let parameter =
        if
          (peek cursor).#kind = Lexer.Name
          || (peek cursor).#kind = Lexer.Underscore
        then Some (binder cursor Explicit)
        else None
      in
      if Option.is_some parameter && accept cursor Lexer.Colon then (
        let domain = expression cursor (depth + 1) None line in
        expect cursor Lexer.Right_paren;
        expect cursor Lexer.Arrow;
        let codomain = expression cursor (depth + 1) floor line in
        node cursor first codomain.last
          (Function (Option.get parameter, domain, codomain)))
      else (
        cursor.position <- after_open;
        let inner = expression cursor (depth + 1) None line in
        expect cursor Lexer.Right_paren;
        node cursor first cursor.position (Group inner))
  | _ ->
      fail cursor
        ("unsupported expression token: " ^ Lexer.kind_name token.#kind)

let pragma cursor =
  let index = take cursor in
  let text = Lexer.text cursor.tokens index in
  if not (String.ends_with ~suffix:"#-}" text) then
    fail cursor "malformed pragma";
  let body = String.sub text 3 (String.length text - 6) in
  let words =
    String.map (function '\n' | '\r' | '\t' -> ' ' | c -> c) body
    |> String.split_on_char ' '
    |> List.filter (fun word -> word <> "")
  in
  match words with
  | "OPTIONS" :: options
    when List.for_all
           (fun option -> option = "--safe" || option = "--without-K")
           options ->
      ()
  | _ ->
      raise
        (Error
           { token = index; message = "unsupported pragma or compiler option" })

let same_name cursor name =
  let current = peek cursor in
  let original = Lexer.token cursor.tokens name in
  current.#kind = Lexer.Name
  && current.#length = original.#length
  && Source.equal_slice
       (Lexer.source cursor.tokens)
       ~start:current.#start
       (Lexer.source cursor.tokens)
       ~other_start:original.#start ~length:current.#length

type parsed_clause = #{ parameters : pattern list; body : expression }

let clause_follows cursor column name =
  if (peek cursor).#column <> column || not (same_name cursor name) then false
  else
    let next = ref (cursor.position + 1) in
    while Lexer.is_trivia (Lexer.token cursor.tokens !next).#kind do
      incr next
    done;
    (Lexer.token cursor.tokens !next).#kind <> Lexer.Colon

let clause cursor column name =
  let head = peek cursor in
  if head.#column <> column || not (same_name cursor name) then
    fail cursor "expected a matching function clause";
  ignore (take cursor);
  let parameters = ref [] in
  while (peek cursor).#kind <> Lexer.Equals do
    if at_boundary cursor (Some column) head.#line then
      fail cursor "expected definition equals";
    parameters := parameter cursor 0 :: !parameters
  done;
  ignore (take cursor);
  let body = expression cursor 0 (Some column) head.#line in
  #{ parameters = List.rev !parameters; body }

let definition cursor column =
  let first = peek cursor in
  if first.#kind <> Lexer.Name then fail cursor "unsupported declaration";
  let name = take cursor in
  expect cursor Lexer.Colon;
  let signature = expression cursor 0 (Some column) first.#line in
  let definition = peek cursor in
  if
    definition.#column <> column
    || definition.#line <= first.#line
    || not (same_name cursor name)
  then fail cursor "expected a matching definition after its signature";
  let first_clause = clause cursor column name in
  let additional = ref [] in
  while clause_follows cursor column name do
    let next = clause cursor column name in
    additional :=
      { parameters = next.#parameters; body = next.#body } :: !additional
  done;
  Definition
    {
      name;
      signature;
      parameters = first_clause.#parameters;
      body = first_clause.#body;
      additional_clauses = List.rev !additional;
    }

let datatype cursor column =
  let first = peek cursor in
  ignore (take cursor);
  if (peek cursor).#kind <> Lexer.Name then
    fail cursor "expected a datatype name";
  let name = take cursor in
  expect cursor Lexer.Colon;
  let signature = expression cursor 0 (Some column) first.#line in
  if not (word cursor "where") then fail cursor "expected datatype where";
  ignore (take cursor);
  let constructor_column = (peek cursor).#column in
  let constructors = ref [] in
  while not (at_boundary cursor (Some column) first.#line) do
    let first = peek cursor in
    if first.#column <> constructor_column || first.#kind <> Lexer.Name then
      fail cursor "expected an aligned constructor declaration";
    let name = take cursor in
    expect cursor Lexer.Colon;
    let signature = expression cursor 0 (Some constructor_column) first.#line in
    constructors := { name; signature } :: !constructors
  done;
  Datatype { name; signature; constructors = List.rev !constructors }

let parse ?(max_depth = 128) ?(max_nodes = 100_000) tokens =
  if max_depth < 0 || max_nodes < 0 then
    invalid_arg "Surface.parse: negative limit";
  if Lexer.has_errors tokens then
    raise (Error { token = 0; message = "source contains lexical errors" });
  let cursor = { tokens; position = 0; nodes = 0; max_nodes; max_depth } in
  while (peek cursor).#kind = Lexer.Pragma do
    pragma cursor
  done;
  let module_name =
    if word cursor "module" then (
      ignore (take cursor);
      let component () =
        if
          (peek cursor).#kind <> Lexer.Name
          && (peek cursor).#kind <> Lexer.Underscore
        then fail cursor "expected a module name";
        take cursor
      in
      let names = ref [ component () ] in
      while accept cursor Lexer.Dot do
        names := component () :: !names
      done;
      if not (word cursor "where") then fail cursor "expected module where";
      ignore (take cursor);
      List.rev !names)
    else []
  in
  let reversed = ref [] in
  let column = (peek cursor).#column in
  while (peek cursor).#kind <> Lexer.End do
    let first = peek cursor in
    if first.#column <> column then
      fail cursor "inconsistent top-level indentation";
    let declaration =
      if word cursor "data" then datatype cursor column
      else definition cursor column
    in
    reversed := declaration :: !reversed
  done;
  {
    tokens;
    declarations = List.rev !reversed;
    module_name;
    tree = lazy (Lexer.tree (Tree.create_store ~capacity:0) tokens);
  }
