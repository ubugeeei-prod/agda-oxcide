open Core
open Context
open Session

(* Operators. *)

let classify e ctx (atom : Parse.expr) =
  match atom.form with
  | Parse.Ident when atom.first = atom.last ->
      let name = text e atom.first in
      if local 0 name ctx.names >= 0 then Mixfix.Atom atom
      else if Scope.find e.scope name <> None then Mixfix.Atom atom
      else
        let notations = Scope.notations e.scope name in
        let locals =
          List.filter_map
            (fun candidate ->
              if String.contains candidate '_' then
                match Mixfix.notation candidate Mixfix.default_fixity with
                | Some notation
                  when Array.exists (String.equal name) notation.parts ->
                    Some notation
                | _ -> None
              else None)
            ctx.names
        in
        if notations = [] && locals = [] then Mixfix.Atom atom
        else Mixfix.Part (atom, name, locals @ notations)
  | _ -> Mixfix.Atom atom

let resolve_operators e ctx (atoms : Parse.expr list) =
  let tokens = Array.of_list (List.map (classify e ctx) atoms) in
  match Mixfix.resolve tokens with
  | Ok tree -> tree
  | Error position ->
      let atom =
        match tokens.(position) with
        | Mixfix.Atom atom | Mixfix.Part (atom, _, _) -> atom
      in
      fail e atom.first "could not parse this operator application"

let tree_of e ctx (expr : Parse.expr) =
  match expr.form with
  | Parse.Raw_app atoms -> resolve_operators e ctx atoms
  | _ -> Mixfix.Leaf expr

let tree_token (tree : Parse.expr Mixfix.tree) =
  let rec first = function
    | Mixfix.Leaf (atom : Parse.expr) -> atom.first
    | Mixfix.Apply (head, _) -> first head
    | Mixfix.Operator (_, (origin : Parse.expr), arguments) -> (
        match arguments with
        | argument :: _ -> min origin.first (first argument)
        | [] -> origin.first)
  in
  first tree

let nat_literal e token =
  match int_of_string_opt (text e token) with
  | Some number when number >= 0 -> number
  | _ -> fail e token "natural literal is outside the supported range"

type argument = {
  arg_visibility : visibility;
  arg_name : string option;
  arg_tree : Parse.expr Mixfix.tree;
}

let argument_of e (tree : Parse.expr Mixfix.tree) =
  match tree with
  | Mixfix.Leaf { form = Parse.Braces inner; _ } -> (
      match inner.form with
      | Parse.Named (name, value) ->
          {
            arg_visibility = Implicit;
            arg_name = Some (text e name);
            arg_tree = Mixfix.Leaf value;
          }
      | _ ->
          {
            arg_visibility = Implicit;
            arg_name = None;
            arg_tree = Mixfix.Leaf inner;
          })
  | Mixfix.Leaf { form = Parse.Double_braces inner; _ } -> (
      match inner.form with
      | Parse.Named (name, value) ->
          {
            arg_visibility = Instance;
            arg_name = Some (text e name);
            arg_tree = Mixfix.Leaf value;
          }
      | _ ->
          {
            arg_visibility = Instance;
            arg_name = None;
            arg_tree = Mixfix.Leaf inner;
          })
  | _ -> { arg_visibility = Explicit; arg_name = None; arg_tree = tree }

let subscript_level name prefix =
  (* [Set₁₂] spells a universe level in subscript digits. *)
  let size = String.length prefix in
  if String.length name <= size || String.sub name 0 size <> prefix then None
  else
    let rec digits position level =
      if position = String.length name then Some level
      else if
        position + 2 < String.length name
        && name.[position] = '\xe2'
        && name.[position + 1] = '\x82'
        && Char.code name.[position + 2] >= 0x80
        && Char.code name.[position + 2] <= 0x89
        && level < 1_000_000
      then
        digits (position + 3)
          ((level * 10) + Char.code name.[position + 2] - 0x80)
      else None
    in
    digits size 0

let closed_level_term level =
  let rec go term count =
    if count = 0 then term else go (App (Def Core.level_suc, term)) (count - 1)
  in
  go (Def Core.level_zero) level

let closed_level level = VLevel (level, [])

let lambda_names e (bindings : Parse.binding list) =
  List.concat_map
    (fun (binding : Parse.binding) ->
      List.map
        (fun name ->
          (name, binding.visibility, binding.type_, binding.irrelevant))
        binding.names)
    bindings
  |> List.map (fun (name, visibility, type_, irrelevant) ->
         let visibility =
           match visibility with
           | Parse.Explicit -> Explicit
           | Parse.Implicit -> Implicit
           | Parse.Instance -> Instance
         in
         let spelling =
           if (Lex.token e.tokens name).#kind = Lex.Underscore then "_"
           else text e name
         in
         (name, spelling, visibility, type_, irrelevant))

let visibility_of = function
  | Parse.Explicit -> Explicit
  | Parse.Implicit -> Implicit
  | Parse.Instance -> Instance

let binder_spelling e name =
  if (Lex.token e.tokens name).#kind = Lex.Underscore then "_" else text e name
