open Core
open Context
open Session
open Operators
open Metas
open Generalization

(* The parameters of a module, a datatype, or a record. The generalizable
   variables their types mention are bound before them, as hidden
   parameters. Unlike in a signature this is decided before the types are
   elaborated: a variable is bound once for the telescope, except that a
   level which a variable's type mentions is that variable's own. *)

(* Whether a generalizable variable is declared to be a level. *)
let is_level e (ctx : ctx) index =
  let variable = e.session.generalizables.(index) in
  match variable.variable_type.form with
  | Parse.Ident -> (
      match
        Core.force e.core
          (eval e ctx
             (in_source e variable (fun origin ->
                  let captured = captured_context origin variable ctx in
                  fst
                    (Expression.check_type origin captured
                       variable.variable_type))))
      with
      | VDef (id, []) -> id = Core.level_type
      | _ -> false)
  | _ -> false

let rec bind_generalized e ctx bound index =
  if List.exists (fun (other, _) -> Int.equal other index) !bound then ctx
  else
    let variable = e.session.generalizables.(index) in
    let dependencies =
      in_source e variable (fun origin ->
          let captured = captured_context origin variable ctx in
          List.rev (generalized origin captured [] variable.variable_type []))
    in
    (* A level already bound by this telescope is shared. Otherwise a level
       mentioned by a variable's type belongs to that variable: [A] and [B]
       of type [Set a] each get one. *)
    let own, shared =
      List.partition
        (fun (index, _) ->
          (not (List.mem_assoc index !bound)) && is_level e ctx index)
        dependencies
    in
    let ctx =
      List.fold_left
        (fun ctx (index, _) -> bind_generalized e ctx bound index)
        ctx shared
    in
    let first_own = ctx.level in
    let ctx =
      List.fold_left
        (fun ctx (index, _) ->
          let level = e.session.generalizables.(index) in
          bind e ctx ""
            {
              name = variable.variable ^ "." ^ level.variable;
              visibility = Implicit;
              irrelevant = false;
            }
            (VDef (Core.level_type, [])))
        ctx own
    in
    let shared =
      List.map (fun (index, name) -> (List.assoc index !bound, name)) shared
    in
    let own =
      List.mapi (fun offset (_, name) -> (first_own + offset, name)) own
    in
    let mark = Core.meta_count e.core in
    let type_ =
      in_source e variable (fun origin ->
          let captured =
            captured_context ~dependencies:(own @ shared) origin variable ctx
          in
          fst (Expression.check_type origin captured variable.variable_type))
    in
    settle e;
    (* A level that the type leaves open, as in [Whatever : Set _], is
       generalized as well: it becomes a hidden level before the variable. *)
    let open_levels =
      List.filter_map
        (fun obligation ->
          Option.map
            (fun meta -> (meta, obligation))
            (open_level e ctx mark obligation))
        e.obligations
      |> List.sort_uniq (fun (left, _) (right, _) -> Int.compare left right)
    in
    let binder name = { name; visibility = Implicit; irrelevant = false } in
    let bind_variable ctx type_ =
      bound := (index, ctx.level) :: !bound;
      bind e ctx variable.variable (binder variable.variable) type_
    in
    match open_levels with
    | [] -> bind_variable ctx (eval e ctx type_)
    | levels ->
        let term =
          abstract_metas ~arity:ctx.level (List.map fst levels)
            (quote e ctx (eval e ctx type_))
        in
        (* The metavariables themselves are of no further use. *)
        List.iter
          (fun (_, obligation) ->
            Core.equate e.core obligation.obligation_ctx.level
              (Core.force e.core obligation.obligation_meta)
              Core.zero_level)
          levels;
        let ctx =
          List.fold_left
            (fun ctx _ ->
              bind e ctx "" (binder "ℓ") (VDef (Core.level_type, [])))
            ctx levels
        in
        bind_variable ctx (eval e ctx term)

(* Bind the parameters of a module or a datatype. With [generalize], the
   generalizable variables that the parameters' types mention become hidden
   parameters before all of them, as they would become hidden arguments of a
   signature. A name that an earlier parameter binds is that parameter. *)
let bind_parameters ?(generalize = false) ?(patterns = false) ?local e ctx
    (params : Parse.binding list) =
  let ctx =
    if not generalize then ctx
    else
      let _, found =
        List.fold_left
          (fun (bound, found) (binding : Parse.binding) ->
            let found =
              match binding.type_ with
              | Some type_ -> generalized e ctx bound type_ found
              | None -> found
            in
            (List.map (text e) binding.names @ bound, found))
          ([], []) params
      in
      let bound = ref [] in
      List.fold_left
        (fun ctx (index, _) -> bind_generalized e ctx bound index)
        ctx (List.rev found)
  in
  let rec bind_group ctx shared = function
    | [] -> ctx
    | (binding : Parse.binding) :: rest -> (
        let bind_one ctx spelling type_ =
          bind e ctx
            (if spelling = "_" then "" else spelling)
            {
              name = spelling;
              visibility = visibility_of binding.visibility;
              irrelevant = binding.irrelevant;
            }
            type_
        in
        let annotation origin =
          Core.set_origin e.core origin;
          match binding.type_ with
          | Some type_ -> (
              match shared with
              | Some (previous, value) when previous == type_ -> value
              | _ -> eval e ctx (fst (Expression.check_type e ctx type_)))
          | None -> eval e ctx (fresh_meta e ctx)
        in
        let continue_with_type inner type_ =
          let shared =
            match (binding.type_, rest) with
            | Some previous, { Parse.type_ = Some next; _ } :: _
              when previous == next ->
                Some (previous, type_)
            | _ -> None
          in
          bind_group inner shared rest
        in
        match (binding.local, binding.pattern) with
        | Some declaration, _ -> (
            (* [(open M e)]: [local] elaborates it where it stands. *)
            match local with
            | Some elaborate -> bind_group (elaborate ctx declaration) None rest
            | None ->
                unsupported e declaration.token
                  "a declaration in this telescope")
        | None, Some pattern when not patterns ->
            unsupported e pattern.first "a pattern in a parameter telescope"
        | None, Some pattern ->
            (* [((a , b) : T)] and [(p@(a , b) : T)]: one parameter, and names
             for its parts that are definitions inside the module. *)
            let type_ = annotation pattern.first in
            let inner =
              bind_one ctx
                (match binding.names with
                | name :: _ -> binder_spelling e name
                | [] -> "_")
                type_
            in
            let private_ = e.private_ and defined = e.defined in
            e.private_ <- true;
            e.defined <- [];
            Binders.bind_pattern e inner
              (tree_of ~sections:false e inner pattern)
              (Var 0) type_;
            let inner = hide e.defined inner in
            e.private_ <- private_;
            e.defined <- defined;
            continue_with_type inner type_
        | None, None -> (
            match (binding.type_, binding.names) with
            | Some _, first :: _ ->
                let type_ = annotation first in
                let inner =
                  List.fold_left
                    (fun ctx name ->
                      bind_one ctx (binder_spelling e name) type_)
                    ctx binding.names
                in
                continue_with_type inner type_
            | None, _ ->
                let inner =
                  List.fold_left
                    (fun ctx name ->
                      Core.set_origin e.core name;
                      let type_ = eval e ctx (fresh_meta e ctx) in
                      bind_one ctx (binder_spelling e name) type_)
                    ctx binding.names
                in
                bind_group inner None rest
            | Some _, [] -> bind_group ctx None rest))
  in
  bind_group ctx None params
