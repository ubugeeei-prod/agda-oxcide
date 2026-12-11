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
  let module_ =
    if keyword cursor "module" then (
      ignore (take cursor);
      true)
    else false
  in
  { module_; name = name cursor }

let import_items cursor =
  expect cursor Lex.Left_paren;
  let items = ref [] in
  while kind cursor <> Lex.Right_paren do
    items := import_item cursor :: !items;
    if kind cursor <> Lex.Right_paren then expect cursor Lex.Semicolon
  done;
  ignore (take cursor);
  List.rev !items

(* The directives after the name of a module that is opened or imported:
   any number of [using], [hiding], [renaming], and [public], in any order.
   Lists of one kind are joined in the order they are written. *)
let directive cursor =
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
        let fixity =
          if kind cursor = Lex.Keyword then rename_fixity cursor else None
        in
        let to_ = name cursor in
        renaming := { from; to_; fixity } :: !renaming;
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
