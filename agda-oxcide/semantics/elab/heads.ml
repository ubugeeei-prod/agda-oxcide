open Core
open Context
open Session
open Operators
open Metas

type head =
  | Head_term of term * value
  | Head_constructors of int list
  | Head_sort of universe

let global_reference e ctx id prefix =
  let global = Core.global e.core id in
  let prefix = min prefix ctx.level in
  let term = ref (Def id) in
  let type_ = ref global.type_value in
  for slot = 0 to prefix - 1 do
    term := App (!term, Var (ctx.level - 1 - slot));
    type_ := instantiate_pi e !type_ (slot_value ctx slot)
  done;
  (!term, !type_)

let relevant_use e ctx token index =
  if e.erasing = 0 && (List.nth ctx.binders index).irrelevant then
    fail e token
      (Printf.sprintf
         "%s is irrelevant, so it cannot be used in a relevant position"
         (List.nth ctx.names index))

let head_of_entity e ctx token = function
  | Global (id, prefix) ->
      if e.erasing = 0 && Hashtbl.mem e.session.irrelevant id then
        fail e token
          "this projection of an irrelevant field can only be used in an \
           irrelevant position";
      let term, type_ = global_reference e ctx id prefix in
      Head_term (term, type_)
  | Constructors ids -> Head_constructors ids
  | Sort_name universe -> Head_sort universe
  | Generalizable _ ->
      fail e token
        "a generalizable variable can only be used in a type signature"
  | Notation _ ->
      fail e token "a notation can only be used with all of its parts"

let head_of_name e ctx token name =
  let index = local 0 name ctx.names in
  if index >= 0 then (
    relevant_use e ctx token index;
    Head_term (Var index, List.nth ctx.types index))
  else
    match Scope.find e.scope name with
    | Some entry -> head_of_entity e ctx token entry.entity
    | None -> fail e token ("not in scope: " ^ name)

let head_of_atom e ctx (atom : Parse.expr) =
  match atom.form with
  | Parse.Ident when atom.first = atom.last -> (
      let name = text e atom.first in
      let index = local 0 name ctx.names in
      if index >= 0 then (
        relevant_use e ctx atom.first index;
        Some (Head_term (Var index, List.nth ctx.types index)))
      else
        match Scope.find e.scope name with
        | Some entry -> Some (head_of_entity e ctx atom.first entry.entity)
        | None -> (
            let sort prefix universe =
              match
                (subscript_level name prefix, Scope.find e.scope prefix)
              with
              | Some level, Some { entity = Sort_name found; _ }
                when found = universe ->
                  Some level
              | _ -> None
            in
            match (sort "Set" Set_name, sort "Prop" Prop_name) with
            | Some level, _ ->
                Some
                  (Head_term
                     ( Sort (Universe (closed_level_term level)),
                       VSort (VUniverse (closed_level (level + 1))) ))
            | None, Some level ->
                Some
                  (Head_term
                     ( Sort (Proposition (closed_level_term level)),
                       VSort (VUniverse (closed_level (level + 1))) ))
            | None, None -> fail e atom.first ("not in scope: " ^ name)))
  | Parse.Ident -> (
      match find_entity e atom with
      | Some entity -> Some (head_of_entity e ctx atom.first entity)
      | None ->
          fail e atom.first ("not in scope: " ^ Parse.name_text e.tokens atom))
  | _ -> None

let constructor_type e ctx id =
  (* Parameters are not stored in constructor terms; fresh metas stand for
     them until the expected type or the arguments determine them. *)
  let info = constructor_of e id in
  let type_ = ref (Core.global e.core id).type_value in
  for _ = 1 to info.parameters do
    match Core.force e.core !type_ with
    | VPi (_, domain, closure) ->
        let meta = typed_meta e ctx (Core.origin e.core) domain in
        type_ := Core.instantiate e.core closure (eval e ctx meta)
    | _ -> raise (Internal "constructor parameter telescope")
  done;
  !type_
