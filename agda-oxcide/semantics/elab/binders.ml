open Core
open Context
open Session
open Operators

let record_pattern_type e ctx token entity type_ =
  match (entity, Core.force e.core type_) with
  | Some (Constructors [ id ]), (VFlex _ as unknown) ->
      let info = constructor_of e id in
      let data = info.datatype in
      if Core.eta_record e.core data then (
        let rec apply remaining value type_ =
          if remaining = 0 then value
          else
            match Core.force e.core type_ with
            | VPi (_, domain, closure) ->
                Core.tick e.core;
                let arg = eval e ctx (Metas.typed_meta e ctx token domain) in
                apply (remaining - 1)
                  (Core.apply e.core value arg)
                  (Core.instantiate e.core closure arg)
            | _ -> raise (Internal "record parameter telescope")
        in
        let inferred =
          apply info.parameters
            (VDef (data, []))
            (Core.global e.core data).type_value
        in
        unify e ctx token inferred unknown;
        inferred)
      else unknown
  | _, known -> known

(* Take a value of a record type apart by a constructor pattern. A record
   with eta is its constructor applied to its projections, so the pattern
   cannot fail: each name it binds becomes a definition, local to what
   follows, whose value is the projection. *)
let rec visit_pattern ~irrelevant_error e ctx (tree : Parse.expr Mixfix.tree)
    term type_ (variable @ local) =
  if Option.is_some irrelevant_error then Core.tick e.core;
  let constructor token name entity arguments (variable @ local) =
    match (entity, record_pattern_type e ctx token entity type_) with
    | Some (Constructors ids), VDef (data, spine) -> (
        match datatype_of e data with
        | Some ({ record = true; eta = true; _ } as info)
          when List.mem info.constructors.(0) ids ->
            if List.length arguments <> Array.length info.projections then
              unsupported e token
                "a pattern binder that does not name every field";
            let value = eval e ctx term in
            let parameters =
              take info.parameters (arguments_of_spine spine) @ [ value ]
            in
            let rec fields field arguments (variable @ local) =
              match arguments with
              | [] -> ()
              | argument :: rest ->
                  (* The type of a field is its projection's type at the
                     record's parameters and at the value. *)
                  (match irrelevant_error with
                  | Some error when info.irrelevant.(field) ->
                      unsupported e (tree_token e argument) error
                  | _ -> ());
                  let projection = info.projections.(field) in
                  let field_type =
                    List.fold_left (instantiate_pi e)
                      (Core.global e.core projection).type_value parameters
                  in
                  visit_pattern ~irrelevant_error e ctx argument
                    (Proj (term, field, projection))
                    field_type variable;
                  fields (field + 1) rest variable
            in
            fields 0 arguments variable
        | _ ->
            fail e token
              "a pattern binder needs the constructor of a record with eta")
    | Some (Constructors _), _ ->
        fail e token
          "a pattern binder needs the constructor of a record with eta"
    | _ -> fail e token ("not a constructor: " ^ name)
  in
  match tree with
  | Mixfix.Leaf { form = Parse.Paren inner; _ } ->
      visit_pattern ~irrelevant_error e ctx
        (tree_of ~sections:false ~constructors:true e ctx inner)
        term type_ variable
  | Mixfix.Leaf { form = Parse.Underscore; _ } -> ()
  | Mixfix.Leaf ({ form = Parse.Ident; _ } as atom) when atom.first = atom.last
    -> (
      match
        pattern_entity e atom.first
          (Option.map
             (fun (entry : entity Scope.entry) -> entry.entity)
             (Scope.find e.scope (text e atom.first)))
      with
      | Some (Constructors _) as entity ->
          constructor atom.first (text e atom.first) entity [] variable
      | _ -> variable atom term type_)
  | Mixfix.Leaf ({ form = Parse.Ident; _ } as atom) ->
      constructor atom.first (text e atom.last) (find_entity e atom) [] variable
  | Mixfix.Operator (name, origin, arguments) ->
      let entity =
        Option.bind (operator_scope e origin) (fun scope ->
            Option.map
              (fun (entry : entity Scope.entry) -> entry.entity)
              (Scope.find scope name))
      in
      constructor origin.first name entity arguments variable
  | Mixfix.Apply (Mixfix.Leaf ({ form = Parse.Ident; _ } as head), arguments) ->
      constructor head.first (text e head.last) (find_entity e head) arguments
        variable
  | tree -> fail e (tree_token e tree) "this is not a pattern for a binder"

let bind_pattern ?(lambda = false) e ctx tree term type_ =
  let irrelevant_error =
    if lambda then Some "an irrelevant record field in a lambda binder"
    else None
  in
  visit_pattern ~irrelevant_error e ctx tree term type_
    (fun (atom : Parse.expr) term type_ ->
      let spelling = text e atom.first in
      if lambda && Spellings.mem spelling e.declared then
        fail e atom.first ("repeated pattern variable: " ^ spelling);
      let id = add_function e ctx spelling (quote e ctx type_) in
      let rec wrap count tree =
        if count = 0 then tree else wrap (count - 1) (Bind tree)
      in
      install e id (wrap ctx.level (Body term));
      capture_let_value e id;
      declare e spelling (global_entity id ctx.level 0))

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
    (tree_of ~sections:false ~constructors:true e ctx pattern)
    (Var 0) domain;
  let result = continue (hide e.defined ctx) in
  e.scope <- scope;
  e.exports <- exports;
  e.defined <- defined;
  e.declared <- declared;
  e.private_ <- private_;
  result
