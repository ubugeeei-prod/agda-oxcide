open Core
open Context
open Session
open Operators

(* Take a value of a record type apart by a constructor pattern. A record
   with eta is its constructor applied to its projections, so the pattern
   cannot fail: each name it binds becomes a definition, local to what
   follows, whose value is the projection. *)
let rec bind_pattern ?(lambda = false) e ctx (tree : Parse.expr Mixfix.tree)
    term type_ =
  if lambda then Core.tick e.core;
  let variable (atom : Parse.expr) =
    let spelling = text e atom.first in
    if lambda && Spellings.mem spelling e.declared then
      fail e atom.first ("repeated pattern variable: " ^ spelling);
    let id = add_function e ctx spelling (quote e ctx type_) in
    let rec wrap count tree =
      if count = 0 then tree else wrap (count - 1) (Bind tree)
    in
    install e id (wrap ctx.level (Body term));
    declare e spelling (global_entity id ctx.level 0)
  in
  let constructor token name arguments =
    match (Scope.find e.scope name, Core.force e.core type_) with
    | Some { entity = Constructors ids; _ }, VDef (data, spine) -> (
        match datatype_of e data with
        | Some ({ record = true; eta = true; _ } as info)
          when List.mem info.constructors.(0) ids ->
            if List.length arguments <> Array.length info.projections then
              unsupported e token
                "a pattern binder that does not name every field";
            let value = eval e ctx term in
            List.iteri
              (fun field argument ->
                (* The type of a field is its projection's type at the
                   record's parameters and at the value. *)
                if lambda && info.irrelevant.(field) then
                  unsupported e (tree_token e argument)
                    "an irrelevant record field in a lambda binder";
                let projection = info.projections.(field) in
                let field_type =
                  List.fold_left (instantiate_pi e)
                    (Core.global e.core projection).type_value
                    (take info.parameters (arguments_of_spine spine) @ [ value ])
                in
                bind_pattern ~lambda e ctx argument
                  (Proj (term, field, projection))
                  field_type)
              arguments
        | _ ->
            fail e token
              "a pattern binder needs the constructor of a record with eta")
    | Some { entity = Constructors _; _ }, _ ->
        fail e token
          "a pattern binder needs the constructor of a record with eta"
    | _ -> fail e token ("not a constructor: " ^ name)
  in
  match tree with
  | Mixfix.Leaf { form = Parse.Paren inner; _ } ->
      bind_pattern ~lambda e ctx
        (tree_of ~sections:false e ctx inner)
        term type_
  | Mixfix.Leaf { form = Parse.Underscore; _ } -> ()
  | Mixfix.Leaf ({ form = Parse.Ident; _ } as atom) when atom.first = atom.last
    -> (
      match
        pattern_entity e atom.first
          (Option.map
             (fun (entry : entity Scope.entry) -> entry.entity)
             (Scope.find e.scope (text e atom.first)))
      with
      | Some (Constructors _) -> constructor atom.first (text e atom.first) []
      | _ -> variable atom)
  | Mixfix.Operator (name, origin, arguments) ->
      constructor origin.first name arguments
  | Mixfix.Apply (Mixfix.Leaf ({ form = Parse.Ident; _ } as head), arguments)
    when head.first = head.last ->
      constructor head.first (text e head.first) arguments
  | tree -> fail e (tree_token e tree) "this is not a pattern for a binder"

(* Projection names live only in the rest of this binder's scope. The
   argument itself occupies the most recent slot. *)
let scoped_pattern ?(lambda = false) e ctx pattern domain continue =
  let scope = e.scope and exports = e.exports in
  let defined = e.defined and declared = e.declared in
  let private_ = e.private_ in
  e.private_ <- true;
  e.defined <- [];
  if lambda then e.declared <- Spellings.of_list [];
  bind_pattern ~lambda e ctx
    (tree_of ~sections:false e ctx pattern)
    (Var 0) domain;
  let result = continue (hide e.defined ctx) in
  e.scope <- scope;
  e.exports <- exports;
  e.defined <- defined;
  e.declared <- declared;
  e.private_ <- private_;
  result
