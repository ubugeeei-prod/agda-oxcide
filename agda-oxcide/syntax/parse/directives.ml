open Concrete
open Cursor

let rename_fixity cursor =
  let associativity =
    if keyword cursor "infixl" then Some Left
    else if keyword cursor "infixr" then Some Right
    else if keyword cursor "infix" then Some Non
    else None
  in
  match associativity with
  | None -> None
  | Some associativity ->
      let token = take cursor in
      let level = fixity_level cursor token in
      Some { associativity; level; token }

(* One name of a directive: [x], or [module M] for the module alone. *)
let import_item cursor =
  let module_ = accept_keyword cursor "module" in
  { module_; name = name cursor }

(* A parenthesized list separated by semicolons: [(a; b; c)]. *)
let parenthesized cursor item =
  expect cursor Lex.Left_paren;
  let items = ref [] in
  while kind cursor <> Lex.Right_paren do
    items := item cursor :: !items;
    if kind cursor <> Lex.Right_paren then expect cursor Lex.Semicolon
  done;
  ignore (take cursor);
  List.rev !items

(* [x to y], optionally giving [y] a fixity: [x to infixl 6 y]. *)
let rename cursor =
  let from = import_item cursor in
  expect_word cursor "to";
  let fixity = rename_fixity cursor in
  { from; to_ = name cursor; fixity }

(* The directives after the name of a module that is opened or imported:
   any number of [using], [hiding], [renaming], and [public], in any order.
   Lists of one kind are joined in the order they are written. *)
let directive cursor =
  let using = ref None in
  let hiding = ref [] in
  let renaming = ref [] in
  let public_keyword = ref None in
  let running = ref true in
  while !running do
    if accept_keyword cursor "using" then
      let items = parenthesized cursor import_item in
      using := Some (Option.value !using ~default:[] @ items)
    else if accept_keyword cursor "hiding" then
      hiding := !hiding @ parenthesized cursor import_item
    else if accept_keyword cursor "renaming" then
      renaming := !renaming @ parenthesized cursor rename
    else if keyword cursor "public" then (
      let token = take cursor in
      if !public_keyword = None then public_keyword := Some token)
    else running := false
  done;
  {
    using = !using;
    hiding = !hiding;
    renaming = !renaming;
    public_keyword = !public_keyword;
  }
