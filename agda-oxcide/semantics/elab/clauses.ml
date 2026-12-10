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
                    if List.exists (Int.equal constructor) ids then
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

(* Ellipses retain the source tokens of the inherited patterns. Names
   written in the clause take precedence over those inherited from earlier
   clauses, regardless of how the auxiliary telescope orders their slots.
   Equation names from [with ... in] yield to pattern variables. *)
let name_slots e (p : problem) (row : row) =
  let ctx = p.ctx in
  match row.bindings with
  | [] -> ctx
  | bindings ->
      let names = Array.of_list ctx.names in
      let binders = Array.of_list ctx.binders in
      let clause = row.rhs.node.token in
      let rec shadowed (binding : binding) = function
        | [] -> false
        | other :: rest
          when other != binding && String.equal binding.name other.name ->
            let equation = List.memq binding p.equations in
            let other_equation = List.memq other p.equations in
            if equation <> other_equation then equation || shadowed binding rest
            else if
              binding.token = other.token
              || (not equation) && binding.token >= clause
                 && other.token >= clause
            then
              fail e binding.token ("repeated pattern variable: " ^ binding.name)
            else other.token > binding.token || shadowed binding rest
        | _ :: rest -> shadowed binding rest
      in
      List.iter
        (fun binding ->
          if not (shadowed binding bindings) then (
            let index = ctx.level - 1 - binding.slot in
            names.(index) <- binding.name;
            binders.(index) <- { (binders.(index)) with name = binding.name }))
        bindings;
      { ctx with names = Array.to_list names; binders = Array.to_list binders }

exception Undecided_split of int * string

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
      | [] -> if row.rest <> [] then introduce e p row else finish e p row
      | active ->
          (* Try another split when its refinements can settle an earlier
             one. An absurd pattern can also need a constraint from an
             argument that has yet to be introduced. *)
          let rec attempt first absurd_waiting = function
            | [] -> (
                match first with
                | Some (token, message) ->
                    if
                      absurd_waiting && row.rest <> []
                      &&
                      match Core.force e.core p.target with
                      | VPi _ -> true
                      | _ -> false
                    then introduce e p row
                    else fail e token message
                | None -> raise (Internal "no split to attempt"))
            | (pattern, slot) :: rest -> (
                let token, absurd =
                  match pattern with
                  | P_con (_, _, token) -> (token, false)
                  | P_absurd token -> (token, true)
                  | _ -> (row.rhs.node.token, false)
                in
                match Core.force e.core (slot_value p.ctx slot) with
                | VRigid (variable, []) -> (
                    match split e p row variable absurd token with
                    | tree -> tree
                    | exception Undecided_split (token, message) ->
                        attempt
                          (if first = None then Some (token, message) else first)
                          (absurd_waiting || absurd) rest)
                | other ->
                    fail e token
                      ("cannot match on " ^ show e p.ctx other
                     ^ ": it is not a variable or a constructor"))
          in
          attempt None false active)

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
  if absurd && row.rhs.node.body <> None then
    fail e token "an absurd clause cannot have a right-hand side";
  if
    absurd
    && (row.rhs.node.where_ <> None
       || row.rhs.node.rewrites <> []
       || row.rhs.node.withs <> [])
  then unsupported e token "an absurd clause with auxiliary declarations";
  if variable < p.flexible then
    fail e token
      "cannot match on a variable that is bound outside this definition";
  (* Under an irrelevant field nothing is used relevantly, so an irrelevant
     argument may be matched there as any other. *)
  if (slot_binder p.ctx variable).irrelevant && (not absurd) && e.erasing = 0
  then fail e token "cannot match on an irrelevant argument";
  match constructor_cases e p variable with
  | None ->
      fail e token
        ("cannot match on a value of type "
        ^ show e p.ctx (slot_type p.ctx variable)
        ^ ": it is not a defined datatype")
  | Some (data, cases) ->
      let name constructor =
        Core.short_name (Core.global e.core constructor).name
      in
      (* Decide every constructor before compiling any branch, so an
         undecided split leaves no trace. *)
      Array.iter
        (fun ((constructor, _, outcome) as case) ->
          match outcome with
          | Undecided reason ->
              raise
                (Undecided_split
                   ( token,
                     Printf.sprintf
                       "cannot decide whether the constructor %s applies: %s"
                       (name constructor) reason ))
          | Refined _ when absurd && not (excluded e p data case) ->
              raise
                (Undecided_split
                   ( token,
                     Printf.sprintf
                       "this pattern is not absurd: the constructor %s applies"
                       (name constructor) ))
          | Refined _ | Excluded -> ())
        cases;
      let branches =
        Array.map
          (fun (_, fields, outcome) ->
            match outcome with
            | Excluded | Undecided _ -> None
            | Refined _ when absurd -> None
            | Refined (ctx, value) ->
                let ctx = refine e ctx ~flexible:p.flexible variable value in
                let target = refresh e ctx p.target in
                Some (fields, compile e { p with ctx; target }))
          cases
      in
      if absurd then row.rhs.node.used <- true;
      Split { slot = variable; data; branches }

and finish e p (row : row) =
  let ctx = name_slots e p row in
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
  | equation :: rest ->
      e.hooks.rewriting e p ctx equation { rhs with rewrites = rest }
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
            | Some (Parse.Local_where declarations) ->
                e.hooks.local_block_tree e ctx declarations leaf
            | Some (Parse.Named_where module_) ->
                let owner = Core.global e.core p.owner in
                let public =
                  match Scope.find e.exports (Core.short_name owner.name) with
                  | Some { entity = Global (id, _, _); _ } -> id = p.owner
                  | _ -> false
                in
                e.hooks.named_where e ~public ~outer:p.flexible ctx module_ leaf
            ))
