open Core
open Context
open Session

let rec term_has_meta = function
  | Meta _ -> true
  | Var _ | Def _ | Con _ | Lit _ | Sort (Omega _) -> false
  | Lam (_, body) -> term_has_meta body
  | Pi (_, domain, body) -> term_has_meta domain || term_has_meta body
  | App (fn, argument) -> term_has_meta fn || term_has_meta argument
  | Proj (record, _, _) -> term_has_meta record
  | Sort (Universe level | Proposition level) -> term_has_meta level

let sort_has_meta e level = function
  | VUniverse value | VProposition value ->
      term_has_meta (Core.quote e.core level value)
  | VOmega _ -> false

(* The sort of a function type. A codomain level that is still a metavariable
   mentions the bound variable only because metavariables are applied to every
   variable in scope; it is equated with one that cannot mention it. *)
let function_sort e ctx domain codomain =
  let core = e.core in
  let codomain =
    match codomain with
    | (VUniverse level | VProposition level)
      when term_has_meta (Core.quote core (ctx.level + 1) level) -> (
        let outer = eval e ctx (fresh_meta e ctx) in
        let depth = Core.depth core in
        match Core.equate core (ctx.level + 1) level outer with
        | () -> (
            match codomain with
            | VProposition _ -> VProposition outer
            | _ -> VUniverse outer)
        | exception Mismatch ->
            Core.restore_depth core depth;
            codomain)
    | codomain -> codomain
  in
  Core.pi_sort core ctx.level domain codomain

(* The type of a neutral value, read from its head and eliminations. Lambdas
   and constructors have no inferable type here. *)
let rec type_of e ctx value =
  match Core.force e.core value with
  | VRigid (variable, spine) ->
      if variable >= ctx.level then None
      else
        spine_type e (slot_type ctx variable)
          (VRigid (variable, []))
          (List.rev spine)
  | VDef (id, _) when id = Core.erased -> None
  | VDef (id, spine) | VBlocked (id, spine, _) ->
      spine_type e (Core.global e.core id).type_value
        (Core.eval e.core [] (Def id))
        (List.rev spine)
  | VSort sort -> Some (VSort (Core.successor_sort e.core sort))
  | VLevel _ -> Some (VDef (Core.level_type, []))
  | VLit (Nat _) -> Option.map (fun nat -> VDef (nat, [])) (builtin e "NATURAL")
  | VPi (binder, domain, closure) -> (
      match Option.map (Core.force e.core) (type_of e ctx domain) with
      | Some (VSort domain_sort) -> (
          let inner = bind e ctx "" binder domain in
          let codomain =
            Core.instantiate e.core closure (VRigid (ctx.level, []))
          in
          match Option.map (Core.force e.core) (type_of e inner codomain) with
          | Some (VSort codomain_sort)
            when sort_has_meta e (ctx.level + 1) codomain_sort ->
              None
          | Some (VSort codomain_sort) ->
              Some
                (VSort (Core.pi_sort e.core ctx.level domain_sort codomain_sort))
          | _ -> None)
      | _ -> None)
  | VFlex _ | VLam _ | VCon _ | VLit _ -> None

and spine_type e type_ head = function
  | [] -> Some type_
  | EApp argument :: rest -> (
      match Core.force e.core type_ with
      | VPi (_, _, closure) ->
          spine_type e
            (Core.instantiate e.core closure argument)
            (Core.apply e.core head argument)
            rest
      | _ -> None)
  | EProj (field, projection) :: rest -> (
      match Core.force e.core type_ with
      | VDef (data, spine) -> (
          match datatype_of e data with
          | Some ({ record = true; _ } as info) -> (
              let parameters =
                take info.parameters (arguments_of_spine spine)
              in
              let constructor =
                ref
                  (List.fold_left (instantiate_pi e)
                     (Core.global e.core info.constructors.(0)).type_value
                     parameters)
              in
              for index = 0 to field - 1 do
                constructor :=
                  instantiate_pi e !constructor
                    (Core.project e.core head index info.projections.(index))
              done;
              match Core.force e.core !constructor with
              | VPi (_, domain, _) ->
                  spine_type e domain
                    (Core.project e.core head field projection)
                    rest
              | _ -> None)
          | _ -> None)
      | _ -> None)

(* A metavariable inserted for an argument of a known type. Once it is solved,
   the type of its solution must agree with that type; this is what determines
   universe levels such as the [a] in [{A : Set a}]. *)
let typed_meta e ctx token type_ =
  let term = fresh_meta e ctx in
  e.obligations <-
    {
      obligation_ctx = ctx;
      obligation_meta = eval e ctx term;
      obligation_type = type_;
      obligation_token = token;
    }
    :: e.obligations;
  term

let settle e =
  let progress = ref true in
  while !progress do
    let solved = Core.solved_count e.core in
    let pending = List.rev e.obligations in
    e.obligations <- [];
    List.iter
      (fun obligation ->
        match Core.force e.core obligation.obligation_meta with
        | VFlex _ -> e.obligations <- obligation :: e.obligations
        | solution -> (
            match type_of e obligation.obligation_ctx solution with
            | Some inferred ->
                unify e obligation.obligation_ctx obligation.obligation_token
                  inferred obligation.obligation_type
            | None ->
                (* Not inferable yet when the solution still has unsolved
                   parts; try again after more is known. *)
                if
                  term_has_meta
                    (Core.quote e.core obligation.obligation_ctx.level solution)
                then e.obligations <- obligation :: e.obligations))
      pending;
    progress := Core.solved_count e.core <> solved && e.obligations <> []
  done

let finish_declaration e mark =
  settle e;
  (match Core.retry e.core with
  | Some equation ->
      let names = generic_names equation.level in
      fail e equation.origin
        (Printf.sprintf "%s !=< %s"
           (Core.print e.core names
              (Core.quote e.core equation.level equation.left))
           (Core.print e.core names
              (Core.quote e.core equation.level equation.right)))
  | None -> ());
  for meta = mark to Core.meta_count e.core - 1 do
    if not (Core.meta_solved e.core meta) then
      fail e
        (Core.meta_origin e.core meta)
        "unsolved metavariable: this implicit argument cannot be inferred"
  done;
  if e.nesting = 0 then (
    e.obligations <- [];
    match Core.postponed e.core with
    | equation :: _ -> fail e equation.origin "unsolved constraint"
    | [] -> ())
