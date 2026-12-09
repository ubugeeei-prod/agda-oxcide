open Core
open Context
open Session
open Patterns
open Indices

(* Decompose constructor patterns against slots whose value is already a
   constructor: bind each field to a defined slot and drop rows that name
   another constructor. Returns the terms of the new slots in creation order. *)
let rec normalize e (p : problem) bounds =
  let found =
    List.find_map
      (fun row ->
        List.find_map
          (fun (pattern, slot) ->
            match pattern with
            | P_con _ ->
                Option.map
                  (fun (constructor, fields) -> (slot, constructor, fields))
                  (canonical e p.ctx slot)
            | _ -> None)
          row.active)
      p.rows
  in
  match found with
  | None -> (p, List.rev bounds)
  | Some (slot, constructor, fields) ->
      let info = constructor_of e constructor in
      let parameters =
        match Core.force e.core (slot_type p.ctx slot) with
        | VDef (_, spine) -> take info.parameters (arguments_of_spine spine)
        | _ -> raise (Internal "constructor value without a datatype type")
      in
      let type_ =
        ref
          (List.fold_left (instantiate_pi e)
             (Core.global e.core constructor).type_value parameters)
      in
      let ctx = ref p.ctx in
      let bounds = ref bounds in
      let slots =
        List.map
          (fun field ->
            match Core.force e.core !type_ with
            | VPi (binder, domain, closure) ->
                let slot = !ctx.level in
                bounds := quote e !ctx field :: !bounds;
                ctx := define e !ctx "" binder domain field;
                type_ := Core.instantiate e.core closure field;
                slot
            | _ -> raise (Internal "constructor field telescope"))
          fields
      in
      let binders = field_binders e constructor in
      let rows =
        List.filter_map
          (fun row ->
            let here, others =
              List.partition (fun (_, other) -> other = slot) row.active
            in
            List.fold_left
              (fun row (pattern, _) ->
                match (row, pattern) with
                | None, _ -> None
                | Some row, P_con (ids, arguments, token) ->
                    if List.mem constructor ids then
                      Some
                        (List.fold_left absorb row
                           (List.combine
                              (align e token binders arguments)
                              slots))
                    else None
                | Some _, P_absurd _ -> None
                | Some row, _ -> Some row)
              (Some { row with active = others })
              here)
          p.rows
      in
      normalize e { p with ctx = !ctx; rows } !bounds

let name_slots e ctx (bindings : binding list) =
  let names = Array.of_list ctx.names in
  let binders = Array.of_list ctx.binders in
  List.iter
    (fun (binding : binding) ->
      if
        List.exists
          (fun (other : binding) ->
            other != binding && String.equal other.name binding.name)
          bindings
      then fail e binding.token ("repeated pattern variable: " ^ binding.name);
      let index = ctx.level - 1 - binding.slot in
      names.(index) <- binding.name;
      binders.(index) <- { (binders.(index)) with name = binding.name })
    bindings;
  { ctx with names = Array.to_list names; binders = Array.to_list binders }

let rec compile e (p : problem) =
  let p, bounds = normalize e p [] in
  List.fold_right
    (fun term tree -> Bound (term, tree))
    bounds (compile_normal e p)

and compile_normal e p =
  match p.rows with
  | [] -> (
      (* No clause is left. The case is still covered when a variable has an
         empty type, possibly an argument that was not introduced yet. *)
      let rec empty slot =
        if slot >= p.ctx.level then None
        else if
          List.nth p.ctx.bound (p.ctx.level - 1 - slot) && uninhabited e p slot
        then Some slot
        else empty (slot + 1)
      in
      match empty p.flexible with
      | Some slot -> (
          match Core.force e.core (slot_type p.ctx slot) with
          | VDef (data, _) ->
              let info = Option.get (datatype_of e data) in
              Split
                {
                  slot;
                  data;
                  branches = Array.make (Array.length info.constructors) None;
                }
          | _ -> raise (Internal "empty slot type"))
      | None -> (
          match Core.force e.core p.target with
          | VPi (binder, domain, closure) ->
              let slot = p.ctx.level in
              let ctx = bind e p.ctx "" binder domain in
              let target =
                Core.instantiate e.core closure (VRigid (slot, []))
              in
              let exposed =
                {
                  exposed_slot = slot;
                  exposed_visibility = binder.visibility;
                  exposed_name = binder.name;
                }
              in
              Bind
                (compile_normal e
                   { p with ctx; target; exposed = exposed :: p.exposed })
          | _ ->
              let arguments =
                List.rev_map
                  (fun exposed ->
                    show e p.ctx (slot_value p.ctx exposed.exposed_slot))
                  p.exposed
              in
              fail e p.owner_token
                ("incomplete pattern matching: no clause covers "
                ^ String.concat " "
                    (List.map (fun text -> "(" ^ text ^ ")") arguments))))
  | row :: _ -> (
      match row.active with
      | (pattern, slot) :: _ -> (
          let token, absurd =
            match pattern with
            | P_con (_, _, token) -> (token, false)
            | P_absurd token -> (token, true)
            | _ -> (row.rhs.node.token, false)
          in
          match Core.force e.core (slot_value p.ctx slot) with
          | VRigid (variable, []) -> split e p row variable absurd token
          | other ->
              fail e token
                ("cannot match on " ^ show e p.ctx other
               ^ ": it is not a variable or a constructor"))
      | [] -> if row.rest <> [] then introduce e p row else finish e p row)

and introduce e p (first : row) =
  match Core.force e.core p.target with
  | VPi (binder, domain, closure) ->
      let slot = p.ctx.level in
      let ctx = bind e p.ctx "" binder domain in
      let target = Core.instantiate e.core closure (VRigid (slot, [])) in
      let rows =
        List.map
          (fun row ->
            match row.rest with
            | pattern :: rest
              when pattern.visibility = binder.visibility
                   &&
                   match pattern.argument with
                   | None -> true
                   | Some name -> String.equal name binder.name ->
                absorb { row with rest } (pattern.pattern, slot)
            | _ when binder.visibility <> Explicit -> row
            | [] ->
                fail e row.rhs.node.token
                  "the clauses of one function need the same number of \
                   arguments"
            | pattern :: _ ->
                fail e pattern.origin "unexpected hidden argument pattern")
          p.rows
      in
      let exposed =
        {
          exposed_slot = slot;
          exposed_visibility = binder.visibility;
          exposed_name = binder.name;
        }
      in
      Bind
        (compile e { p with ctx; target; rows; exposed = exposed :: p.exposed })
  | other ->
      let token =
        match first.rest with
        | pattern :: _ -> pattern.origin
        | [] -> first.rhs.node.token
      in
      fail e token
        ("too many arguments: the remaining type is " ^ show e p.ctx other)

and split e p (row : row) variable absurd token =
  if variable < p.flexible then
    fail e token
      "cannot match on a variable that is bound outside this definition";
  if
    (List.nth p.ctx.binders (p.ctx.level - 1 - variable)).irrelevant
    && not absurd
  then fail e token "cannot match on an irrelevant argument";
  match Core.force e.core (slot_type p.ctx variable) with
  | VDef (data, spine) when datatype_of e data <> None ->
      let info = Option.get (datatype_of e data) in
      if not info.defined then
        fail e token "cannot match on a datatype before it is defined";
      let arguments = arguments_of_spine spine in
      let parameters = take info.parameters arguments in
      let indices = drop info.parameters arguments in
      let branches =
        Array.map
          (fun constructor ->
            let fields = (constructor_of e constructor).fields in
            let type_ =
              ref
                (List.fold_left (instantiate_pi e)
                   (Core.global e.core constructor).type_value parameters)
            in
            let ctx = ref p.ctx in
            let values = ref [] in
            for _ = 1 to fields do
              match Core.force e.core !type_ with
              | VPi (binder, domain, closure) ->
                  let field = VRigid (!ctx.level, []) in
                  ctx := bind e !ctx "" binder domain;
                  values := field :: !values;
                  type_ := Core.instantiate e.core closure field
              | _ -> raise (Internal "constructor field telescope")
            done;
            let targets =
              match Core.force e.core !type_ with
              | VDef (_, spine) ->
                  drop info.parameters (arguments_of_spine spine)
              | _ -> raise (Internal "constructor target")
            in
            match
              unify_indices e !ctx ~flexible:p.flexible
                (List.combine indices targets)
            with
            | Impossible -> None
            | Stuck reason ->
                fail e token
                  (Printf.sprintf
                     "cannot decide whether the constructor %s applies: %s"
                     (Core.short_name (Core.global e.core constructor).name)
                     reason)
            | Unified ctx ->
                if absurd then
                  fail e token
                    (Printf.sprintf
                       "this pattern is not absurd: the constructor %s applies"
                       (Core.short_name (Core.global e.core constructor).name));
                let value =
                  List.fold_left (Core.apply e.core)
                    (Core.eval e.core [] (Con constructor))
                    (List.rev !values)
                in
                let value = refresh e ctx value in
                let ctx = refine e ctx ~flexible:p.flexible variable value in
                let target = refresh e ctx p.target in
                Some (fields, compile e { p with ctx; target }))
          info.constructors
      in
      if absurd then row.rhs.node.used <- true;
      Split { slot = variable; data; branches }
  | other ->
      fail e token
        ("cannot match on a value of type " ^ show e p.ctx other
       ^ ": it is not a datatype")

and finish e p (row : row) =
  let ctx = name_slots e p.ctx row.bindings in
  List.iter
    (fun ((expr : Parse.expr), slot) ->
      match expr.form with
      | Parse.Underscore -> ()
      | _ -> (
          let term = Expression.check e ctx expr (slot_type ctx slot) in
          Core.set_origin e.core expr.first;
          try
            Core.equate e.core ctx.level (eval e ctx term) (slot_value ctx slot)
          with Mismatch ->
            fail e expr.first
              (Printf.sprintf
                 "this dot pattern is %s, but the position is forced to be %s"
                 (show_term e ctx term)
                 (show e ctx (slot_value ctx slot)))))
    (List.rev row.dots);
  body e p ctx row.rhs

and body e p ctx (rhs : rhs) =
  match rhs.rewrites with
  | equation :: rest -> e.hooks.rewriting e p ctx equation { rhs with rewrites = rest }
  | [] ->
      let node = rhs.node in
      if node.withs <> [] then (
        if node.where_ <> None then
          unsupported e node.token "a where block on a with clause";
        e.hooks.with_abstraction e p ctx node)
      else (
        node.used <- true;
        match node.body with
        | None ->
            fail e node.token
              "this clause has no right-hand side and no absurd pattern"
        | Some expr -> (
            let leaf ctx = Body (Expression.check e ctx expr p.target) in
            match node.where_ with
            | None -> leaf ctx
            | Some declarations -> e.hooks.local_block_tree e ctx declarations leaf))
