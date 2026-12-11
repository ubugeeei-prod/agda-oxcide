open Core
open Context
open Session

(* Whether a term has a metavariable that is still to be solved. One that
   stands for a generalizable variable is not: it is what it will stay. *)
let rec term_has_meta e = function
  | Meta meta -> not (Ids.mem e.session.kept_types meta)
  | Var _ | Def _ | Con _ | Lit _
  | Sort (Omega _ | Strict_omega _ | Interval_universe | Level_universe) ->
      false
  | Lam (_, body) -> term_has_meta e body
  | Pi (_, domain, body) -> term_has_meta e domain || term_has_meta e body
  | App (fn, argument) -> term_has_meta e fn || term_has_meta e argument
  | Proj (record, _, _) -> term_has_meta e record
  | Sort (Universe level | Proposition level | Strict level) ->
      term_has_meta e level

let sort_has_meta e level = function
  | VUniverse value | VProposition value | VStrict value ->
      term_has_meta e (Core.quote e.core level value)
  | VOmega _ | VStrict_omega _ | VInterval_universe | VLevel_universe -> false

(* In monomorphic modules an inferred universe level cannot depend on any
   local variable. Ordinary term metavariables keep their scope. *)
let fresh_universe_level e ctx =
  if Options.universe_polymorphism e.options then eval e ctx (fresh_meta e ctx)
  else VFlex (Core.fresh_meta e.core, [])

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
  | VLit (Text _) -> Option.map (fun id -> VDef (id, [])) (builtin e "STRING")
  | VLit (Character _) ->
      Option.map (fun id -> VDef (id, [])) (builtin e "CHAR")
  | VLit (Word _) -> Option.map (fun id -> VDef (id, [])) (builtin e "WORD64")
  | VLit (Name _) -> Option.map (fun id -> VDef (id, [])) (builtin e "QNAME")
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
          | Some (VSort codomain_sort) -> (
              try
                Some
                  (VSort
                     (Core.pi_sort e.core ctx.level domain_sort codomain_sort))
              with Invalid_function_sort -> None)
          | _ -> None)
      | _ -> None)
  | VFlex (meta, spine) -> (
      match Ids.find_opt e.session.kept_types meta with
      | Some (arity, type_) when List.length spine >= arity ->
          (* The metavariable over the variables it was made over, then
             whatever it is applied to beyond those. *)
          let own = List.rev spine in
          spine_type e type_
            (VFlex (meta, List.rev (take arity own)))
            (drop arity own)
      | _ -> None)
  | VLam _ | VCon _ -> None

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
let expect_meta_type e ctx token meta type_ =
  e.obligations <-
    {
      obligation_ctx = ctx;
      obligation_meta = meta;
      obligation_type = type_;
      obligation_token = token;
    }
    :: e.obligations

let typed_meta e ctx token type_ =
  let term = fresh_meta e ctx in
  expect_meta_type e ctx token (eval e ctx term) type_;
  term

(* An omitted hidden irrelevant argument, or an omitted irrelevant field: as
   upstream, a metavariable that must be solved, so evidence is required
   even though its value is erased. Conversion can solve it from erased
   evidence that it meets. *)
let irrelevant_meta e ctx token type_ =
  let id = Core.meta_count e.core in
  e.erasing <- e.erasing + 1;
  let meta = typed_meta e ctx token type_ in
  e.erasing <- e.erasing - 1;
  Core.mark_irrelevant_goal e.core id;
  App (Def Core.erased, meta)

(* Make the type of a solution agree with the type its position demands.
   A solution that is a function has no type to read off, but against a
   function type its body can be examined under the bound variable: that is
   how [λ x → B x] tells the level of [B]. [false] when nothing could be
   read. *)
let rec conform e ctx token solution expected =
  match Core.force e.core solution with
  | VLam _ as solution -> (
      match Core.force e.core expected with
      | VPi (binder, domain, closure) ->
          let variable = VRigid (ctx.level, []) in
          conform e
            (bind e ctx "" binder domain)
            token
            (Core.apply e.core solution variable)
            (Core.instantiate e.core closure variable)
      | _ -> false)
  | solution -> (
      match type_of e ctx solution with
      | Some inferred ->
          unify e ctx token inferred expected;
          true
      | None -> false)

(* A metavariable whose type is a record with eta-equality is the record's
   constructor applied to metavariables for its fields, since every value of
   the record is. For a record without fields that settles it, which is how
   [_ : ⊤] is known. A generalizable record instead stands for the whole
   implicit argument. Expanding it would leave unrelated field metas. *)
let expand_eta e meta obligation =
  let ctx = obligation.obligation_ctx in
  let token = obligation.obligation_token in
  let eta_record type_ =
    match Core.force e.core type_ with
    | VDef (data, spine) -> (
        match datatype_of e data with
        | Some ({ record = true; eta = true; defined = true; _ } as info) ->
            Some (info, spine)
        | _ -> None)
    | _ -> None
  in
  (* The record's constructor applied to a fresh metavariable per field. *)
  let record_value inner (info : Core.datatype) spine =
    Core.tick e.core;
    let constructor = info.constructors.(0) in
    let type_ =
      ref
        (List.fold_left (instantiate_pi e)
           (Core.global e.core constructor).type_value
           (take info.parameters (arguments_of_spine spine)))
    in
    let term = ref (Con constructor) in
    for _ = 1 to (constructor_of e constructor).fields do
      match Core.force e.core !type_ with
      | VPi (binder, domain, closure) ->
          let field =
            if binder.irrelevant then irrelevant_meta e inner token domain
            else typed_meta e inner token domain
          in
          term := App (!term, field);
          type_ := Core.instantiate e.core closure (eval e inner field)
      | _ -> raise (Internal "record constructor arity")
    done;
    !term
  in
  let equate solution =
    let depth = Core.depth e.core in
    try
      Core.equate e.core ctx.level obligation.obligation_meta
        (eval e ctx solution)
    with Mismatch -> Core.restore_depth e.core depth
  in
  (* A function into an eta record is a function to the constructor applied
     to fields that are functions of the same arguments. Upstream expands a
     metavariable of type [Δ → R] in this way only once an equation projects
     it, as [?f x .π = t] does, so only such a metavariable is expanded. *)
  let projected () =
    List.exists
      (fun (equation : Core.postponed) ->
        Core.tick e.core;
        let projects value =
          match Core.force e.core value with
          | VFlex (found, spine) ->
              Int.equal found meta
              && List.exists
                   (function EProj _ -> true | EApp _ -> false)
                   spine
          | _ -> false
        in
        projects equation.left || projects equation.right)
      (Core.postponed e.core)
  in
  let rec function_value inner binders type_ =
    match Core.force e.core type_ with
    | VPi (binder, domain, closure) ->
        let variable = VRigid (inner.level, []) in
        function_value
          (bind e inner binder.name binder domain)
          (binder :: binders)
          (Core.instantiate e.core closure variable)
    | result -> (
        match eta_record result with
        | Some (info, spine) ->
            let body = record_value inner info spine in
            Some
              (List.fold_left
                 (fun body binder -> Lam (binder, body))
                 body binders)
        | None -> None)
  in
  if not (Ids.mem e.session.kept_types meta) then
    match Core.force e.core obligation.obligation_type with
    | VDef _ as type_ -> (
        match eta_record type_ with
        | Some (info, spine) -> equate (record_value ctx info spine)
        | None -> ())
    | VPi _ as type_ -> (
        match Core.singleton_term e.core ctx.level type_ with
        | Some solution -> equate solution
        | None when projected () -> (
            match function_value ctx [] type_ with
            | Some solution -> equate solution
            | None -> ())
        | None -> ())
    | _ -> ()

let settle e =
  let progress = ref true in
  while !progress do
    let solved = Core.solved_count e.core in
    let pending = List.rev e.obligations in
    e.obligations <- [];
    List.iter
      (fun obligation ->
        match
          ( Core.force e.core obligation.obligation_meta,
            obligation.obligation_meta )
        with
        | VFlex (found, _), VFlex (original, _) when Int.equal found original ->
            expand_eta e found obligation;
            e.obligations <- obligation :: e.obligations
        | solution, _ ->
            (* Solved, if only to another metavariable: one that stands for
               a generalizable variable has a type to compare with. *)
            if
              (not
                 (conform e obligation.obligation_ctx
                    obligation.obligation_token solution
                    obligation.obligation_type))
              (* Not readable yet when the solution still has unsolved
                 parts; try again after more is known. *)
              && term_has_meta e
                   (Core.quote e.core obligation.obligation_ctx.level solution)
            then e.obligations <- obligation :: e.obligations)
      pending;
    progress := Core.solved_count e.core <> solved && e.obligations <> []
  done

(* Expand the unsolved metavariables of a record type with eta that
   [left] or [right] projects, as Agda does when it compares a projection
   of one: [_ls .fst] against [ls .snd .fst] solves the field once [_ls] is
   a pair. [true] when one was expanded. *)
let expand_projected e ctx left right =
  let projected = ref [] in
  let rec visit = function
    | Proj (record, _, _) ->
        (match fst (Core.spine_view [] record) with
        | Meta meta when not (List.mem meta !projected) ->
            projected := meta :: !projected
        | _ -> ());
        visit record
    | App (fn, argument) | Pi (_, fn, argument) ->
        visit fn;
        visit argument
    | Lam (_, body) | Sort (Universe body | Proposition body | Strict body) ->
        visit body
    | Var _ | Def _ | Con _ | Lit _ | Meta _
    | Sort (Omega _ | Strict_omega _ | Interval_universe | Level_universe) ->
        ()
  in
  visit (Core.quote e.core ctx.level left);
  visit (Core.quote e.core ctx.level right);
  match !projected with
  | [] -> false
  | metas ->
      let solved = Core.solved_count e.core in
      List.iter
        (fun obligation ->
          match
            ( Core.force e.core obligation.obligation_meta,
              obligation.obligation_meta )
          with
          | VFlex (found, _), VFlex (original, _)
            when Int.equal found original && List.mem found metas ->
              expand_eta e found obligation
          | _ -> ())
        e.obligations;
      Core.solved_count e.core <> solved

(* The sort of a function type. A codomain level that still has a
   metavariable is first given the chance to be known: a binder written
   without a type has usually been determined by the codomain already, and
   only the obligation that fixes its universe is outstanding. What remains a
   metavariable after that mentions the bound variable only because
   metavariables are applied to every variable in scope; it is equated with
   one that cannot mention it. *)
let used_function_sort e ctx domain codomain =
  let core = e.core in
  (* Only a level that could mention the bound variable is in question: a
     metavariable made outside the binder cannot. *)
  let open_level = function
    | VUniverse level | VProposition level | VStrict level ->
        let term = Core.quote core (ctx.level + 1) level in
        term_has_meta e term && Core.free_in 0 term
    | VOmega _ | VStrict_omega _ | VInterval_universe | VLevel_universe -> false
  in
  if open_level codomain then settle e;
  let codomain =
    match codomain with
    | (VUniverse level | VProposition level) when open_level codomain -> (
        let outer = fresh_universe_level e ctx in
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

(* The sort of a signature is unused. Its level can depend on any argument,
   including the index of a type family. Leave that level unconstrained. *)
let function_sort_error e ctx domain codomain =
  Printf.sprintf "funSort %s %s is not a valid sort"
    (show e ctx (VSort domain))
    (show e ctx (VSort codomain))

let function_sort e ctx token domain codomain =
  if e.sorts_unused && not e.core.level_universe then VOmega 0
  else
    try
      if e.sorts_unused then Core.pi_sort e.core ctx.level domain codomain
      else used_function_sort e ctx domain codomain
    with Invalid_function_sort ->
      fail e token (function_sort_error e ctx domain codomain)

let unsolved e first limit =
  for meta = first to limit - 1 do
    if not (Core.meta_solved e.core meta || Core.meta_frozen e.core meta) then
      fail e
        (Core.meta_origin e.core meta)
        "unsolved metavariable: this implicit argument cannot be inferred"
  done

let settle_constructors e =
  match e.constructor_obligations with
  | [] -> false
  | pending ->
      let progressed = ref false in
      e.constructor_obligations <- [];
      let waiting =
        List.filter
          (fun obligation ->
            let resolved = e.hooks.resolve_constructor e obligation in
            if resolved then progressed := true;
            not resolved)
          pending
      in
      e.constructor_obligations <- e.constructor_obligations @ waiting;
      !progressed

(* Oldest first, so that an instance found earlier can inform a later one. *)
let settle_instances e =
  match e.instance_obligations with
  | [] -> false
  | pending ->
      let progressed = ref false in
      e.instance_obligations <- [];
      let waiting =
        List.filter
          (fun obligation ->
            let solved = e.hooks.resolve_instance e ~final:false obligation in
            if solved then progressed := true;
            not solved)
          (List.rev pending)
      in
      e.instance_obligations <- e.instance_obligations @ List.rev waiting;
      !progressed

let instance_meta (obligation : instance_obligation) =
  match obligation.instance_meta with
  | VFlex (meta, _) -> meta
  | _ -> raise (Internal "instance obligation without a metavariable")

(* Report the first instance due now that its search still cannot settle. *)
let finish_instances e due =
  let pending = List.rev e.instance_obligations in
  List.iter
    (fun obligation ->
      if due (instance_meta obligation) then
        if e.hooks.resolve_instance e ~final:true obligation then
          e.instance_obligations <-
            List.filter
              (fun other -> other != obligation)
              e.instance_obligations)
    pending

let ambiguous_constructor e obligation =
  match obligation.constructor_operands with
  | Postponed_lambda _ ->
      (* Nothing settled its type: check it as it stands, which reports
         what it cannot match on. *)
      e.constructor_obligations <-
        List.filter (fun other -> other != obligation) e.constructor_obligations;
      e.hooks.force_lambda e obligation
  | Bare_constructor | Written_constructor _ ->
      fail e obligation.constructor_token
        "ambiguous constructor: the expected type is not yet known"

(* When checking a saved variable type, the constructor tokens only belong
   to that source. Settle its choices before returning to the caller's file. *)
let rec finish_constructor_scope e =
  match e.constructor_obligations with
  | [] -> ()
  | obligation :: _ ->
      settle e;
      if settle_constructors e then finish_constructor_scope e
      else (
        ambiguous_constructor e obligation;
        finish_constructor_scope e)

(* In an equation [f ?x = c (f y)], the known recursive call can supply the
   fields of [?x]. Use a candidate only when its full type fits the original
   obligation and evaluating the function on it reproduces the result. *)
let recursive_input e obligation id outer recursive result =
  let core = e.core and ctx = obligation.obligation_ctx in
  let expected = obligation.obligation_type in
  let applied spine =
    List.for_all (function EApp _ -> true | EProj _ -> false) spine
  in
  match (Core.force core expected, (Core.global core id).definition) with
  | VDef (data, parameters), Function { tree = Some _; builtin = None; _ }
    when applied outer && applied recursive && applied parameters -> (
      match datatype_of e data with
      | Some info when info.defined && not info.record -> (
          let fields = arguments_of_spine recursive in
          let count = List.length fields in
          let parameters =
            take info.parameters (arguments_of_spine parameters)
          in
          let fn =
            List.fold_left (Core.apply core)
              (VDef (id, []))
              (arguments_of_spine outer)
          in
          let rec check type_ = function
            | [] -> Core.convertible core ctx.level type_ expected
            | argument :: rest -> (
                match (Core.force core type_, type_of e ctx argument) with
                | VPi (binder, domain, closure), Some actual
                  when not binder.irrelevant ->
                    Core.convertible core ctx.level actual domain
                    && check (Core.instantiate core closure argument) rest
                | _ -> false)
          in
          let add_candidate found constructor =
            Core.tick core;
            let arity = (constructor_of e constructor).fields in
            if arity = 0 || arity > count then found
            else
              let fields = drop (count - arity) fields in
              let type_ =
                List.fold_left (instantiate_pi e)
                  (Core.global core constructor).type_value parameters
              in
              if not (check type_ fields) then found
              else
                let candidate = VCon (constructor, List.rev fields) in
                if
                  Core.convertible core ctx.level
                    (Core.apply core fn candidate)
                    result
                then candidate :: found
                else found
          in
          match Array.fold_left add_candidate [] info.constructors with
          | [ candidate ] -> Some candidate
          | _ -> None)
      | _ -> None)
  | _ -> None

(* Every viable input constructor must either produce a positive natural
   or be the uniquely determined input that produces zero. A stuck result
   does not exclude the constructor. *)
let recover_zero_input e (obligation : obligation) id outer =
  let core = e.core and ctx = obligation.obligation_ctx in
  let exception Ambiguous in
  match (Core.global core id).definition with
  | Function { tree = Some _; builtin = None; _ }
    when List.for_all (function EApp _ -> true | EProj _ -> false) outer -> (
      match
        Indices.cases_of_type e ctx ~flexible:ctx.level
          obligation.obligation_type
      with
      | Some (data, cases) -> (
          match datatype_of e data with
          | Some { record = false; _ } -> (
              let fn =
                List.fold_left (Core.apply core)
                  (VDef (id, []))
                  (arguments_of_spine outer)
              in
              let add_candidate found (_, fields, outcome) =
                Core.tick core;
                match outcome with
                | Indices.Excluded -> found
                | Indices.Undecided _ -> raise Ambiguous
                | Indices.Refined (inner, input) -> (
                    match Core.force core (Core.apply core fn input) with
                    | VLit (Nat 0) ->
                        if
                          found = None
                          && List.for_all not (take fields inner.bound)
                        then Some input
                        else raise Ambiguous
                    | VLit (Nat n) when n > 0 -> found
                    | VCon (head, [ _ ]) when head = core.nat_suc -> found
                    | _ -> raise Ambiguous)
              in
              try Array.fold_left add_candidate None cases
              with Ambiguous -> None)
          | _ -> None)
      | None -> None)
  | _ -> None

let obligation_for e level meta unknown =
  List.find_opt
    (fun obligation ->
      obligation.obligation_ctx.level = level
      &&
      match obligation.obligation_meta with
      | VFlex (other, _) ->
          other = meta
          && Core.convertible e.core level obligation.obligation_meta unknown
      | _ -> false)
    e.obligations

(* Compare a blocked type family on every inhabitant of a small enumeration.
   Distinct datatype heads can rule out inhabitants before their arguments
   settle. Conversion probes restore all assignments, and the chosen input
   must still satisfy the entire postponed equation. *)
let enum_input e level id spine blocker result =
  let core = e.core in
  match (Core.global core id).definition with
  | Function { tree = Some _; builtin = None; _ } -> (
      let rec find = function
        | [] -> None
        | EApp (VFlex (meta, _) as unknown) :: _ when meta = blocker ->
            Some unknown
        | EApp (VBlocked (_, operands, found)) :: rest when found = blocker -> (
            Core.tick core;
            let depth = Core.depth core in
            Core.enter core;
            let found = find operands in
            Core.restore_depth core depth;
            match found with Some _ as found -> found | None -> find rest)
        | _ :: rest ->
            Core.tick core;
            find rest
      in
      let depth = Core.depth core in
      let input =
        Fun.protect
          (fun () -> find spine)
          ~finally:(fun () -> Core.restore_depth core depth)
      in
      match input with
      | None -> false
      | Some unknown -> (
          match obligation_for e level blocker unknown with
          | Some { obligation_type; _ } -> (
              match Core.force core obligation_type with
              | VDef (data, []) -> (
                  match datatype_of e data with
                  | Some
                      {
                        defined = true;
                        record = false;
                        parameters = 0;
                        indices = 0;
                        constructors;
                        _;
                      }
                    when Array.length constructors <= 16
                         && Array.for_all
                              (fun id -> (constructor_of e id).fields = 0)
                              constructors ->
                      let rec apply id operands candidate =
                        let depth = Core.depth core in
                        Core.enter core;
                        let value =
                          List.fold_left
                            (fun fn operand ->
                              Core.tick core;
                              match operand with
                              | EApp (VFlex (meta, _) as found)
                                when meta = blocker
                                     && Core.convertible core level found
                                          unknown ->
                                  Core.apply core fn candidate
                              | EApp (VBlocked (nested, operands, found))
                                when found = blocker ->
                                  Core.apply core fn
                                    (apply nested operands candidate)
                              | EApp argument -> Core.apply core fn argument
                              | EProj (field, projection) ->
                                  Core.project core fn field projection)
                            (VDef (id, []))
                            (List.rev operands)
                        in
                        Core.restore_depth core depth;
                        value
                      in
                      let choose (compare @ local) =
                        let rec search position found =
                          if position = Array.length constructors then
                            match found with
                            | Null -> false
                            | This candidate ->
                                Core.try_equate core level unknown candidate
                          else (
                            Core.tick core;
                            let candidate =
                              Core.eval core [] (Con constructors.(position))
                            in
                            let application =
                              Fun.protect
                                (fun () -> apply id spine candidate)
                                ~finally:(fun () ->
                                  Core.restore_depth core depth)
                            in
                            match compare application with
                            | Core.Different -> search (position + 1) found
                            | Core.Fits when found = Null ->
                                search (position + 1) (This candidate)
                            | Core.Fits | Core.Waits -> false)
                        in
                        search 0 Null [@nontail]
                      in
                      let checked_datatype head =
                        match (Core.global core head).definition with
                        | Datatype { defined = true; _ } -> true
                        | _ -> false
                      in
                      (match result with
                      | VDef (target, _) when checked_datatype target ->
                          choose (stack_ fun application ->
                              match Core.force core application with
                              | VDef (head, _) when checked_datatype head ->
                                  if head = target then Core.Fits
                                  else Core.Different
                              | _ -> Core.Waits)
                      | _ -> false)
                      || (choose (stack_ fun application ->
                              Core.probe_equate core level application result)
                         [@nontail])
                  | _ -> false)
              | _ -> false)
          | None -> false))
  | _ -> false

let recover_constructor e level blocked result =
  let core = e.core in
  match (blocked, result) with
  | VBlocked (id, spine, blocker), (VDef _ | VPi _) ->
      enum_input e level id spine blocker result
  | VBlocked (id, EApp (VFlex (meta, _) as unknown) :: outer, blocker), _
    when blocker = meta -> (
      let recover f =
        match obligation_for e level meta unknown with
        | Some obligation -> (
            match f obligation with
            | Some candidate -> Core.try_equate core level unknown candidate
            | None -> false)
        | None -> false
      in
      match result with
      | VLit (Nat 0) ->
          recover (fun obligation -> recover_zero_input e obligation id outer)
      | VCon (_, [ previous ]) -> (
          match Core.force core previous with
          | VBlocked (other, recursive, blocker)
            when other = id && blocker = Core.rigid ->
              recover (fun obligation ->
                  recursive_input e obligation id outer recursive result)
          | _ -> false)
      | _ -> false)
  | _ -> false

(* Finish a declaration: settle type obligations, retry postponed equations,
   and require every metavariable created since [mark] to be solved. With
   [defer], unsolved ones are left for the definition that follows a
   signature; the caller must check them then. *)
let finish_declaration ?(defer = false) ?(also = []) e mark =
  (* A postponed equation that is solved now may solve a metavariable whose
     type holds an obligation, and settling an obligation may let another
     equation through: both are repeated until neither changes anything. *)
  let rec settle_and_retry () =
    settle e;
    let solved = Core.solved_count e.core in
    let resolved = settle_constructors e in
    let found = settle_instances e in
    (match Core.retry e.core with
    | Some equation ->
        let names = generic_names equation.level in
        fail e equation.origin
          (Printf.sprintf "%s !=< %s"
             (render_term e names
                (Core.quote e.core equation.level equation.left))
             (render_term e names
                (Core.quote e.core equation.level equation.right)))
    | None -> ());
    if
      resolved || found
      || Core.solved_count e.core <> solved
      || (not defer)
         && Core.try_stuck_family e.core
              ~recover:(stack_ fun level blocked result ->
                recover_constructor e level blocked result)
    then settle_and_retry ()
  in
  settle_and_retry ();
  if not defer then (
    if e.nesting = 0 && e.deferred = [] && e.erased_instances <> [] then (
      let first = Core.meta_count e.core in
      let requests = List.rev e.erased_instances in
      e.erased_instances <- [];
      List.iter (e.hooks.verify_erased_instance e) requests;
      settle_and_retry ();
      unsolved e first (Core.meta_count e.core));
    let complete = e.nesting = 0 && e.deferred = [] in
    let due meta =
      complete || meta >= mark
      || List.exists (fun (first, limit) -> meta >= first && meta < limit) also
    in
    if e.instance_obligations <> [] then (
      finish_instances e due;
      settle_and_retry ());
    (* Ranges left open by an earlier signature are due now as well. *)
    let due_obligation obligation =
      let meta = obligation.constructor_meta in
      meta >= mark
      || List.exists (fun (first, limit) -> meta >= first && meta < limit) also
    in
    (* A postponed lambda is checked as it stands, and what it solves can
       settle the rest. *)
    let rec force_lambdas () =
      match
        List.find_opt
          (fun obligation ->
            due_obligation obligation
            &&
            match obligation.constructor_operands with
            | Postponed_lambda _ -> true
            | Bare_constructor | Written_constructor _ -> false)
          (List.rev e.constructor_obligations)
      with
      | Some obligation ->
          ambiguous_constructor e obligation;
          settle_and_retry ();
          force_lambdas ()
      | None -> ()
    in
    force_lambdas ();
    List.iter
      (fun obligation ->
        if due_obligation obligation then ambiguous_constructor e obligation)
      e.constructor_obligations;
    List.iter (fun (first, limit) -> unsolved e first limit) also;
    unsolved e mark (Core.meta_count e.core);
    if e.nesting = 0 && e.deferred = [] then (
      e.obligations <- [];
      match Core.postponed e.core with
      | equation :: _ -> fail e equation.origin "unsolved constraint"
      | [] -> ()))

(* Refine a type that is still a metavariable to a function type. The new
   domain and codomain live in that metavariable's own scope, so the solution
   never mentions a variable the metavariable cannot see. Returns [false] when
   the type did not become a function type. *)
let refine_to_function e ctx token binder type_ =
  let core = e.core in
  (match Core.force core type_ with
  | VFlex (_, spine)
    when List.for_all (function EApp _ -> true | EProj _ -> false) spine ->
      let arguments level =
        List.rev_map
          (function
            | EApp value -> Core.quote core level value
            | EProj _ -> raise (Internal "projection in a metavariable spine"))
          spine
      in
      let apply meta level =
        List.fold_left
          (fun fn argument -> App (fn, argument))
          (Meta meta) (arguments level)
      in
      let domain =
        Core.eval core ctx.env (apply (Core.fresh_meta core) ctx.level)
      in
      let codomain =
        App (apply (Core.fresh_meta core) (ctx.level + 1), Var 0)
      in
      unify e ctx token type_
        (VPi (binder, domain, { env = ctx.env; body = codomain }))
  | _ -> ());
  match Core.force core type_ with VPi _ -> true | _ -> false
