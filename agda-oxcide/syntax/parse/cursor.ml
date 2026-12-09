open Concrete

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
  mutable declaration : cursor -> declaration;
}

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
    declaration = (fun _ -> raise Resource_exhausted);
  }
