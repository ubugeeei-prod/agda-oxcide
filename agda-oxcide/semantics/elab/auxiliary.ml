open Core
open Context
open Session
open Metas
open Patterns
open Abstraction

let rewrite e p ctx (equation : Parse.expr) rhs =
  let token = equation.first in
  let equality = equality_type e token in
  let term, type_ = Expression.infer e ctx equation in
  let term, type_ = Heads.insert_implicit e ctx term type_ in
  settle e;
  match Core.force e.core type_ with
  | VDef (id, spine) when id = equality -> (
      match arguments_of_spine spine with
      | [ level; carrier; left; right ] ->
          let size = ctx.level in
          let item =
            {
              item_term = Core.quote e.core size left;
              item_value = left;
              item_type = carrier;
              item_equation =
                Rewrite_equation
                  ( term,
                    Core.quote e.core size level,
                    Core.quote e.core size right );
            }
          in
          abstract e p ctx token [ item ] (fun of_parent _ equation_slots _ _ ->
              let refl =
                match builtin e "REFL" with
                | Some refl -> refl
                | None -> raise (Internal "REFL builtin")
              in
              let bindings = ref [] in
              List.iteri
                (fun index name ->
                  let level = size - 1 - index in
                  if level >= p.flexible && name <> "" then
                    bindings :=
                      { name; slot = of_parent.(level); token } :: !bindings)
                ctx.names;
              [
                {
                  rhs;
                  active = [ (P_con ([ refl ], [], token), equation_slots.(0)) ];
                  bindings = !bindings;
                  dots = [];
                  rest = [];
                };
              ])
      | _ -> raise (Internal "equality arguments"))
  | other ->
      fail e token
        ("rewrite needs a proof of an equation, but this has type "
       ^ show e ctx other)

let with_ e p ctx node =
  node.used <- true;
  let items =
    List.map
      (fun (with_ : Parse.with_expr) ->
        let expr = with_.expression in
        let term, type_ = Expression.infer e ctx expr in
        let term, type_ = Heads.insert_implicit e ctx term type_ in
        settle e;
        let equation =
          match with_.binder with
          | None -> Plain
          | Some binder -> (
              ignore (equality_type e binder);
              match Option.map (Core.force e.core) (type_of e ctx type_) with
              | Some (VSort (VUniverse level)) ->
                  Bound_equation (binder, Core.quote e.core ctx.level level)
              | _ ->
                  fail e expr.first
                    "cannot determine the universe of this with-expression")
        in
        {
          item_term = term;
          item_value = eval e ctx term;
          item_type = type_;
          item_equation = equation;
        })
      node.withs
  in
  match node.withs with
  | { inversion = Some (first, _); _ } :: _ ->
      let patterns =
        List.map
          (fun (item : Parse.with_expr) ->
            match item.inversion with
            | Some (pattern, _) -> pattern_of e ctx pattern
            | None -> raise (Internal "mixed with items"))
          node.withs
      in
      if node.children <> [] then
        fail e node.token "an inline with does not take separate clauses";
      let continuation = { node with token = first.first; withs = [] } in
      abstract ~inline:true e p ctx node.token items
        (fun of_parent equations _ slots _ ->
          let bindings = ref equations in
          List.iteri
            (fun index name ->
              let level = ctx.level - 1 - index in
              Core.tick e.core;
              if
                level >= p.flexible && name <> ""
                && not
                     (List.exists
                        (fun (binding : binding) ->
                          Core.tick e.core;
                          String.equal binding.name name)
                        equations)
              then
                bindings :=
                  { name; slot = of_parent.(level); token = node.token }
                  :: !bindings)
            ctx.names;
          let row =
            {
              rhs = { node = continuation; rewrites = [] };
              active = [];
              bindings = !bindings;
              dots = [];
              rest = [];
            }
          in
          let rec match_patterns index row = function
            | [] -> row
            | pattern :: rest ->
                match_patterns (index + 1)
                  (absorb row (pattern, slots.(index)))
                  rest
          in
          [ match_patterns 0 row patterns ])
  | _ ->
      abstract e p ctx node.token items (fun _ equations _ _ exposed ->
          List.map
            (fun (child : node) ->
              let patterns =
                child.patterns
                @ List.map
                    (fun pattern ->
                      {
                        visibility = Explicit;
                        argument = None;
                        pattern;
                        origin = child.token;
                      })
                    child.with_patterns
              in
              let row =
                {
                  rhs = { node = child; rewrites = child.rewrites };
                  active = [];
                  bindings = [];
                  dots = [];
                  rest = [];
                }
              in
              let rec align row (exposed : exposed list)
                  (patterns : arg_pattern list) =
                match (exposed, patterns) with
                | [], [] -> row
                | [], extra :: _ ->
                    fail e extra.origin
                      "this with-clause has more patterns than its parent"
                | argument :: exposed, pattern :: rest
                  when argument.exposed_visibility = pattern.visibility
                       &&
                       match pattern.argument with
                       | None -> true
                       | Some name -> String.equal name argument.exposed_name ->
                    align
                      (absorb row (pattern.pattern, argument.exposed_slot))
                      exposed rest
                | argument :: exposed, _
                  when argument.exposed_visibility <> Explicit ->
                    align row exposed patterns
                | _ :: _, [] ->
                    fail e child.token
                      "this with-clause has fewer patterns than its parent"
                | _ :: _, pattern :: _ ->
                    fail e pattern.origin "unexpected hidden pattern"
              in
              let row = align row exposed patterns in
              { row with bindings = equations @ row.bindings })
            node.children)
