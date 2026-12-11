open Core
open Context
open Session
open Metas

let target e type_ =
  match Core.force e.core type_ with
  | VDef (head, _) -> (
      match datatype_of e head with
      | Some { defined = true; _ } -> Some head
      | _ -> None)
  | _ -> None

(* An erased local is an instance candidate only in compile-time mode. *)
let usable_erasure e (binder : binder) = e.compile_time > 0 || not binder.erased

let scoped_parameter (binder : binder) =
  (binder.visibility = Implicit && not binder.irrelevant)
  || binder.visibility = Instance

let register_scoped ?(irrelevant = false) e ctx token name id prefix =
  let _, type_ = global_reference e ctx id prefix in
  let rec result level type_ =
    Core.tick e.core;
    match Core.force e.core type_ with
    | VPi (binder, _, closure) when scoped_parameter binder ->
        result (level + 1)
          (Core.instantiate e.core closure (VRigid (level, [])))
    | type_ -> target e type_
  in
  match result ctx.level type_ with
  | Some head ->
      e.scoped_instances <-
        {
          instance_id = id;
          instance_prefix = prefix;
          instance_name = name;
          instance_head = head;
          instance_irrelevant = irrelevant;
        }
        :: e.scoped_instances
  | None ->
      unsupported e token "a local instance without a direct datatype result"

exception Visible

(* Candidate identity is its global ID. Resolve scope entries as they are now,
   including names introduced by imports, openings, and aliases. The common
   case is a direct binding, and qualified traversal is charged to the budget. *)
let visible e id =
  let name = Core.short_name (Core.global e.core id).name in
  let matches = function
    | {
        Scope.entity =
          Global { id = found; prefix = 0; parameters = 0; reexported = false };
        _;
      } ->
        found = id
    | { Scope.entity = Constructors ids; _ } -> List.mem id ids
    | _ -> false
  in
  match Scope.find e.scope name with
  | Some entry when matches entry -> true
  | _ -> (
      let rec visit scope =
        let depth = Core.depth e.core in
        Core.tick e.core;
        Core.enter e.core;
        Scope.fold_names scope () (fun _ entry () ->
            Core.tick e.core;
            if matches entry then raise Visible);
        Scope.fold_modules scope () (fun _ inner () -> visit inner);
        Core.restore_depth e.core depth
      in
      let depth = Core.depth e.core in
      match visit e.scope with
      | () -> false
      | exception Visible ->
          Core.restore_depth e.core depth;
          true
      | exception error ->
          Core.restore_depth e.core depth;
          raise error)

type candidate =
  | Local of int
  | Scoped of term
  | Scoped_call of int * term * value
  | Global_instance of int

exception Waiting_for_indices of string

let rec resolve_now e ctx token ~settled ~trail ~irrelevant domain =
  let head =
    match target e domain with
    | Some head -> head
    | None ->
        unsupported e token "an instance goal without a datatype or record head"
  in
  let selected = ref None in
  let waiting = ref None in
  let compatible = ref None in
  (* A checked local witness settles an erased argument. Its identity
     cannot affect the result, so competing evidence need not be read. *)
  let resolved_erased () = irrelevant && !selected <> None in
  let choose candidate =
    match !selected with
    | None -> selected := Some candidate
    | Some _ -> fail e token ("ambiguous instances for " ^ show e ctx domain)
  in
  let blocked message =
    if irrelevant then waiting := Some message else unsupported e token message
  in
  let rec locals index binders types =
    if not (resolved_erased ()) then
      match (binders, types) with
      | (binder : binder) :: binders, type_ :: types ->
          Core.tick e.core;
          (if
             binder.visibility = Instance
             && ((not binder.irrelevant) || irrelevant || e.erasing > 0)
             && usable_erasure e binder
           then
             if Core.convertible e.core ctx.level type_ domain then
               choose (Local index)
             else
               match Core.force e.core type_ with
               | VFlex _ | VBlocked _ ->
                   blocked "instance search with a blocked local candidate"
               | VDef (local_head, _) when local_head = head ->
                   if
                     term_has_meta e (quote e ctx type_)
                     || term_has_meta e (quote e ctx domain)
                   then
                     let message =
                       "instance search with unresolved local indices"
                     in
                     if settled && irrelevant then
                       match
                         Core.probe_equate e.core ctx.level type_ domain
                       with
                       | Core.Different -> ()
                       | Core.Waits -> blocked message
                       | Core.Fits -> (
                           match !compatible with
                           | None -> compatible := Some (index, type_)
                           | Some _ -> blocked message)
                     else blocked message
               | _ -> ());
          locals (index + 1) binders types
      | [], [] -> ()
      | _ -> raise (Internal "context instance binder and type counts differ")
  in
  locals 0 ctx.binders ctx.types;
  (match (!selected, !waiting, !compatible) with
  | None, None, Some (index, type_)
    when Core.try_equate e.core ctx.level type_ domain ->
      choose (Local index)
  | _ -> ());
  (match !waiting with
  | Some message when not (resolved_erased ()) ->
      raise (Waiting_for_indices message)
  | _ -> ());
  let parameterized = ref None and competing = ref false in
  if not (resolved_erased ()) then
    List.iter
      (fun candidate ->
        Core.tick e.core;
        if
          (not (resolved_erased ()))
          && candidate.instance_head = head
          && candidate.instance_prefix <= ctx.level
          && ((not candidate.instance_irrelevant) || irrelevant || e.erasing > 0)
        then
          let visible =
            match candidate.instance_name with
            | None -> true
            | Some name -> (
                match Scope.find e.scope name with
                | Some { entity = Global { id; _ }; _ } ->
                    id = candidate.instance_id
                | _ -> false)
          in
          if visible then
            let term, type_ =
              global_reference e ctx candidate.instance_id
                candidate.instance_prefix
            in
            if Core.convertible e.core ctx.level type_ domain then
              choose (Scoped term)
            else if irrelevant then
              let rec matches level type_ =
                Core.tick e.core;
                match Core.force e.core type_ with
                | VPi (binder, _, closure) when scoped_parameter binder ->
                    matches (level + 1)
                      (Core.instantiate e.core closure (VRigid (level, [])))
                | type_ ->
                    level > ctx.level
                    && Core.convertible e.core level type_ domain
              in
              let id = candidate.instance_id in
              let active =
                List.exists
                  (fun prior ->
                    Core.tick e.core;
                    prior = id)
                  trail
              in
              if (not active) && matches ctx.level type_ then
                match !parameterized with
                | None -> parameterized := Some (Scoped_call (id, term, type_))
                | Some _ -> competing := true)
      e.scoped_instances;
  (if irrelevant && not (resolved_erased ()) then
     match !parameterized with
     | Some candidate when not !competing -> choose candidate
     | Some _ -> unsupported e token "overlapping parameterized local instances"
     | None -> ());
  (* A candidate has to be in scope, so the module that declares it is among
     the imports: the candidates that the imports bring are all there are. *)
  if not (resolved_erased ()) then
    List.iter
      (fun id ->
        Core.tick e.core;
        if visible e id then choose (Global_instance id))
      (Interface.candidates e.session.view head);
  match !selected with
  | None -> fail e token ("no instance found for " ^ show e ctx domain)
  | Some (Local index) -> Var index
  | Some (Scoped term) -> term
  | Some (Scoped_call (id, term, type_)) ->
      if not settled then
        raise
          (Waiting_for_indices
             "local instance prerequisites are not checked yet");
      let rec insert term type_ pending =
        Core.tick e.core;
        match Core.force e.core type_ with
        | VPi (binder, parameter, closure) when scoped_parameter binder ->
            let argument, pending =
              if binder.irrelevant then (Def Core.erased, parameter :: pending)
              else (typed_meta e ctx token parameter, pending)
            in
            let result =
              Core.instantiate e.core closure (eval e ctx argument)
            in
            insert (App (term, argument)) result pending
        | type_ ->
            if not (Core.try_equate e.core ctx.level type_ domain) then
              fail e token ("no instance found for " ^ show e ctx domain);
            let trail = id :: trail in
            let depth = Core.depth e.core in
            Core.enter e.core;
            Fun.protect
              (fun () ->
                List.iter
                  (fun parameter ->
                    ignore
                      (resolve_now e ctx token ~settled ~trail ~irrelevant:true
                         parameter))
                  (List.rev pending))
              ~finally:(fun () -> Core.restore_depth e.core depth);
            term
      in
      insert term type_ []
  | Some (Global_instance id) ->
      let rec insert term type_ =
        Core.tick e.core;
        match Core.force e.core type_ with
        | VPi
            ( { visibility = Implicit; irrelevant = false; _ },
              parameter,
              closure ) ->
            Core.set_origin e.core token;
            let argument = typed_meta e ctx token parameter in
            let type_ = Core.instantiate e.core closure (eval e ctx argument) in
            insert (App (term, argument)) type_
        | type_ ->
            if Core.try_equate e.core ctx.level type_ domain then term
            else fail e token ("no instance found for " ^ show e ctx domain)
      in
      insert (Def id) (Core.global e.core id).type_value

(* Instance search for a relevant goal, as Agda 2.8.0 does it: the goal is
   [{Γ} → C vs]; each candidate in scope whose type ends in [C] is applied to
   fresh metavariables for its hidden arguments and its result compared with
   [C vs], with every change undone. A definite mismatch discards it. A sole
   survivor is used; several, unless the overlap rules leave one, wait for
   the goal or the candidates to be known better. The instance arguments of
   the chosen candidate are searched for in turn, one level deeper. *)

type head = Head_def of int | Head_var of int

type instance_candidate = {
  candidate_term : term;
  candidate_type : value;
  (* A constructor takes its datatype's parameters from its type only. *)
  candidate_parameters : int;
  candidate_global : int option;
  candidate_overlap : overlap option;
}

type outcome = Found of term | Waiting of string

let hidden (binder : binder) = binder.visibility <> Explicit

(* Apply [term] to an argument for each hidden binder of its type. Instance
   binders are returned with their arguments, in order, to be searched for. *)
let instantiate e ctx ~fresh candidate =
  let rec go term type_ parameters instances =
    Core.tick e.core;
    match Core.force e.core type_ with
    | VPi (binder, domain, closure) when hidden binder ->
        let argument =
          if binder.irrelevant then Def Core.erased else fresh binder domain
        in
        let term = if parameters > 0 then term else App (term, argument) in
        let instances =
          if binder.visibility = Instance then
            (binder, domain, argument) :: instances
          else instances
        in
        go term
          (Core.instantiate e.core closure (eval e ctx argument))
          (parameters - 1) instances
    | result -> (term, result, List.rev instances)
  in
  go candidate.candidate_term candidate.candidate_type
    candidate.candidate_parameters []

(* The class a type ends in, under its hidden binders. *)
let class_of e start type_ =
  let rec go level type_ =
    Core.tick e.core;
    match Core.force e.core type_ with
    | VPi (binder, _, closure) when hidden binder ->
        go (level + 1) (Core.instantiate e.core closure (VRigid (level, [])))
    | VDef (head, _) -> Some (Head_def head)
    (* A function stuck on a variable is the class, as in Agda's
       [getOutputTypeName]; one stuck on a metavariable is not known yet. *)
    | VBlocked (head, _, blocker) when blocker = Core.rigid ->
        Some (Head_def head)
    | VRigid (variable, _) when variable < start -> Some (Head_var variable)
    | _ -> None
  in
  go start type_

(* Registration follows checking the definition. Agda indexes an instance by
   the class its type ends in under hidden binders; one that takes an
   explicit argument, or ends in a variable or a sort, is never a candidate,
   which Agda reports only as a warning. *)
let register e token id =
  let type_ = (Core.global e.core id).type_value in
  match class_of e 0 type_ with
  | Some (Head_def head) ->
      happened e (Interface.Instance { head; candidate = id })
  | Some (Head_var _) | None ->
      (* Agda's [getOutputTypeName]: a visible binder after the hidden ones,
         or a variable or sort as the result. *)
      let rec visible_binder level type_ =
        match Core.force e.core type_ with
        | VPi (binder, _, closure) when hidden binder ->
            visible_binder (level + 1)
              (Core.instantiate e.core closure (VRigid (level, [])))
        | VPi _ -> true
        | _ -> false
      in
      if visible_binder 0 type_ then
        warn e token InstanceWithExplicitArg
          ("Instance declarations with explicit arguments are never considered \
            by instance search, so making "
          ^ Core.short_name (Core.global e.core id).name
          ^ " into an instance has no effect.")
      else
        warn e token WrongInstanceDeclaration
          "Instances should be of type {Γ} → C, where C evaluates to a \
           postulated name or the name of a data or record type, so `instance' \
           is ignored here."

let is_instance e id =
  (match class_of e 0 (Core.global e.core id).type_value with
  | Some (Head_def head) ->
      List.mem id (Interface.candidates e.session.view head)
  | _ -> false)
  || List.exists (fun scoped -> scoped.instance_id = id) e.scoped_instances

let raw_meta e ctx _ _ = Context.fresh_meta e.core ctx

(* An instance argument is solved by search, never by eta expansion, so it is
   no obligation of the ordinary kind. *)
let argument_meta e ctx token (binder : binder) domain =
  if binder.visibility = Instance then Context.fresh_meta e.core ctx
  else typed_meta e ctx token domain

let rec mentions_fresh first = function
  | Meta meta -> meta >= first
  | Var _ | Def _ | Con _ | Lit _
  | Sort
      ( Omega _ | Strict_omega _ | Proposition_omega _ | Interval_universe
      | Level_universe | Size_universe ) ->
      false
  | Lam (_, body) -> mentions_fresh first body
  | Pi (_, domain, body) ->
      mentions_fresh first domain || mentions_fresh first body
  | App (fn, argument) ->
      mentions_fresh first fn || mentions_fresh first argument
  | Proj (record, _, _) -> mentions_fresh first record
  | Sort (Universe level | Proposition level | Strict level) ->
      mentions_fresh first level

(* Compare a candidate with the goal, undoing every change. A candidate that
   fits also returns the solution it would give, unless that still mentions a
   metavariable the comparison made. *)
let check ?(arguments = fun _ -> ()) e ctx candidate goal =
  let first = Core.meta_count e.core in
  let solution = ref None in
  let trial =
    Core.trial ~commit:false e.core (fun () ->
        let term, result, instances =
          instantiate e ctx ~fresh:(raw_meta e ctx) candidate
        in
        Core.equate e.core ctx.level result goal;
        arguments instances;
        let term = Core.quote e.core ctx.level (eval e ctx term) in
        if not (mentions_fresh first term) then solution := Some term)
  in
  (trial, !solution)

let fits e ctx candidate goal = fst (check e ctx candidate goal)

(* [specific] is strictly more specific than [general] when, with the hidden
   variables of [specific] fixed, [general] can be instantiated to it. *)
let specialises e ctx specific general =
  let rec peel ctx type_ =
    Core.tick e.core;
    match Core.force e.core type_ with
    | VPi (binder, domain, closure) when hidden binder ->
        peel
          (bind e ctx binder.name binder domain)
          (Core.instantiate e.core closure (VRigid (ctx.level, [])))
    | type_ -> (ctx, type_)
  in
  let inner, target = peel ctx specific.candidate_type in
  fits e inner general target <> Core.Different

let overlapping c =
  match c.candidate_overlap with
  | Some (Overlapping | Overlaps | Incoherent) -> true
  | _ -> false

let overlappable c =
  match c.candidate_overlap with
  | Some (Overlappable | Overlaps | Incoherent) -> true
  | _ -> false

let incoherent c = c.candidate_overlap = Some Incoherent

let overlaps e ctx newer older =
  (overlapping newer || overlappable older)
  && specialises e ctx newer older
  && not (specialises e ctx older newer)

(* The insertion of Agda's [resolveInstanceOverlap] for any overlap
   relation: drop every candidate that a strictly more specific one
   overlaps, keeping overlapping candidates that lost as guards against
   later ones. [OverlapInsertion.resolve] in instances.agda transcribes it,
   and instances_test.ml compares the two on every small relation. *)
let insert_overlapping ~overlaps ~overlapping ~tick candidates =
  let rec insert_new (survivors, guards) newer = function
    | [] -> ([ newer ], guards)
    | older :: olds as old_items ->
        if overlaps newer older then
          let items, guards = insert_new (survivors, guards) newer olds in
          if (not (overlapping newer)) && overlapping older then (items, guards)
          else (items, older :: guards)
        else if overlaps older newer then
          if overlapping older || not (overlapping newer) then
            (old_items, guards)
          else
            ( List.filter (fun item -> not (overlaps newer item)) old_items,
              newer :: guards )
        else
          let items, guards = insert_new (survivors, guards) newer olds in
          (older :: items, guards)
  in
  let insert newer (survivors, guards) =
    tick ();
    if List.exists (fun guard -> overlaps guard newer) guards then
      (survivors, guards)
    else insert_new (survivors, guards) newer survivors
  in
  fst (List.fold_right insert candidates ([], []))

(* Agda's [resolveInstanceOverlap]. Incoherent candidates sink below the
   coherent survivors. *)
let resolve_overlap e ctx ~settled candidates =
  match candidates with
  | first :: _ when List.for_all incoherent candidates -> [ first ]
  | first :: _
    when List.for_all
           (fun c -> c.candidate_overlap = Some Field_overlap)
           candidates ->
      [ first ]
  | _
    when List.for_all (fun c -> c.candidate_overlap = None) candidates
         || not settled ->
      candidates
  | _ ->
      let survivors =
        insert_overlapping ~overlaps:(overlaps e ctx) ~overlapping
          ~tick:(fun () -> Core.tick e.core)
          candidates
      in
      let global c = c.candidate_global <> None in
      let sunk, coherent = List.partition incoherent survivors in
      if List.for_all global sunk then
        match coherent with [ c ] -> [ c ] | _ -> coherent @ sunk
      else survivors

let relevant_candidate e ~relevant irrelevant =
  (not irrelevant) || (not relevant) || e.erasing > 0

let collect e ctx ~relevant head =
  let found = ref [] in
  let add c = found := c :: !found in
  let waiting = ref false in
  let matches type_ =
    match class_of e ctx.level type_ with
    | Some other -> other = head
    | None -> (
        match Core.force e.core type_ with
        | VFlex _ | VBlocked _ ->
            waiting := true;
            false
        | _ -> false)
  in
  let local term type_ =
    {
      candidate_term = term;
      candidate_type = type_;
      candidate_parameters = 0;
      candidate_global = None;
      candidate_overlap = None;
    }
  in
  (* The instance fields of a variable of an eta record type are candidates
     too, also those of its record fields, as in Agda's [instanceFields]. A
     variable whose type is not known yet may still have some. *)
  let rec fields depth term type_ irrelevant =
    Core.tick e.core;
    match Core.force e.core type_ with
    | VFlex _ -> waiting := true
    | VDef (record, spine) when depth < 16 -> (
        match datatype_of e record with
        | Some ({ record = true; eta = true; defined = true; _ } as info)
          when Array.length info.constructors = 1 ->
            let constructor = Core.global e.core info.constructors.(0) in
            let parameters = take info.parameters (arguments_of_spine spine) in
            let rec walk index type_ =
              Core.tick e.core;
              match Core.force e.core type_ with
              | VPi (binder, domain, closure)
                when index < Array.length info.projections ->
                  let field = Proj (term, index, info.projections.(index)) in
                  let irrelevant = irrelevant || binder.irrelevant in
                  if
                    binder.visibility = Instance
                    && relevant_candidate e ~relevant irrelevant
                    && matches domain
                  then
                    add
                      {
                        (local field domain) with
                        candidate_overlap =
                          Ids.find_opt e.session.overlap
                            info.projections.(index);
                      };
                  fields (depth + 1) field domain irrelevant;
                  walk (index + 1)
                    (Core.instantiate e.core closure (eval e ctx field))
              | _ -> ()
            in
            walk 0
              (List.fold_left (instantiate_pi e) constructor.type_value
                 parameters)
        | _ -> ())
    | _ -> ()
  in
  let rec locals index binders types env =
    match (binders, types, env) with
    | (binder : binder) :: binders, type_ :: types, value :: env ->
        Core.tick e.core;
        if
          binder.visibility = Instance
          && relevant_candidate e ~relevant binder.irrelevant
          && usable_erasure e binder && matches type_
        then add (local (Var index) type_);
        (* Only variables: a let binding is no context variable in Agda. *)
        (match value with
        | VRigid (level, [])
          when level = ctx.level - 1 - index && usable_erasure e binder ->
            fields 0 (Var index) type_ binder.irrelevant
        | _ -> ());
        locals (index + 1) binders types env
    | _ -> ()
  in
  locals 0 ctx.binders ctx.types ctx.env;
  List.iter
    (fun scoped ->
      Core.tick e.core;
      if
        scoped.instance_prefix <= ctx.level
        && relevant_candidate e ~relevant scoped.instance_irrelevant
        &&
        match scoped.instance_name with
        | None -> true
        | Some name -> (
            match Scope.find e.scope name with
            | Some { entity = Global { id; _ }; _ } -> id = scoped.instance_id
            | _ -> false)
      then
        let term, type_ =
          global_reference e ctx scoped.instance_id scoped.instance_prefix
        in
        if matches type_ then
          add
            {
              candidate_term = term;
              candidate_type = type_;
              candidate_parameters = 0;
              candidate_global = None;
              candidate_overlap = None;
            })
    e.scoped_instances;
  (match head with
  | Head_def head ->
      List.iter
        (fun id ->
          Core.tick e.core;
          if
            if Options.qualified_instances e.options then visible e id
            else
              match
                Scope.find e.scope
                  (Core.short_name (Core.global e.core id).name)
              with
              | Some { entity = Global { id = found; _ }; _ } -> found = id
              | Some { entity = Constructors ids; _ } -> List.mem id ids
              | _ -> false
          then
            (* A constructor's term omits its datatype's parameters. *)
            let term, parameters =
              match (Core.global e.core id).definition with
              | Constructor { parameters; _ } -> (Con id, parameters)
              | _ -> (Def id, 0)
            in
            add
              {
                candidate_term = term;
                candidate_type = (Core.global e.core id).type_value;
                candidate_parameters = parameters;
                candidate_global = Some id;
                candidate_overlap = Ids.find_opt e.session.overlap id;
              })
        (List.rev (Interface.candidates e.session.view head))
  | Head_var _ -> ());
  if !waiting then None else Some (List.rev !found)

exception Depth_exhausted of string

let rec search e ctx token ~depth ~relevant goal =
  Core.tick e.core;
  match Core.force e.core goal with
  | VPi (binder, domain, closure) when hidden binder -> (
      let inner = bind e ctx binder.name binder domain in
      let goal = Core.instantiate e.core closure (VRigid (ctx.level, [])) in
      match search e inner token ~depth ~relevant goal with
      | Found body -> Found (Lam (binder, body))
      | waiting -> waiting)
  | target -> (
      match class_of e ctx.level target with
      | None -> (
          match target with
          | VFlex _ | VBlocked _ -> Waiting "the goal's type is not yet known"
          | _ ->
              fail e token
                ("instance search needs a goal whose type is a datatype, \
                  record, postulate, or variable, not " ^ show e ctx target))
      | Some head -> (
          match collect e ctx ~relevant head with
          | None -> Waiting "the type of a candidate is not yet known"
          | Some candidates ->
              choose e ctx token ~depth ~relevant target candidates))

and choose e ctx token ~depth ~relevant goal candidates =
  if depth + 1 > Options.instance_search_depth e.options then
    raise
      (Depth_exhausted
         (Printf.sprintf "instance search depth exhausted (limit %d) for %s"
            (Options.instance_search_depth e.options)
            (show e ctx goal)));
  (* With --backtracking-instance-search, a candidate is kept only if each of
     its instance arguments has a solution or may still get one. A failed
     search for one is a mismatch; an exhausted depth is not. *)
  let arguments instances =
    List.iter
      (fun ((binder : binder), domain, argument) ->
        match
          search e ctx token ~depth:(depth + 1)
            ~relevant:(relevant && not binder.irrelevant)
            domain
        with
        | Found term ->
            if not binder.irrelevant then
              Core.equate e.core ctx.level (eval e ctx argument)
                (eval e ctx term)
        | Waiting _ -> ()
        | exception Error _ -> raise Mismatch)
      instances
  in
  let backtracking = Options.backtracking_instance_search e.options in
  let check candidate =
    if not backtracking then check e ctx candidate goal
    else
      (* What the searches for arguments record is undone with the trial. *)
      let obligations = e.obligations and instances = e.instance_obligations in
      Fun.protect
        (fun () -> check ~arguments e ctx candidate goal)
        ~finally:(fun () ->
          e.obligations <- obligations;
          e.instance_obligations <- instances)
  in
  let solutions = ref [] in
  let checked =
    List.filter_map
      (fun candidate ->
        match check candidate with
        | Core.Different, _ -> None
        | trial, solution ->
            solutions := (candidate, solution) :: !solutions;
            Some (candidate, trial))
      candidates
  in
  (* The same global reached through two scopes is one candidate. *)
  let rec distinct = function
    | [] -> []
    | ((c, _) as first) :: rest ->
        first
        :: distinct
             (List.filter
                (fun (other, _) ->
                  c.candidate_global = None
                  || other.candidate_global <> c.candidate_global)
                rest)
  in
  let checked = distinct checked in
  let settled = List.for_all (fun (_, trial) -> trial = Core.Fits) checked in
  let survivors = resolve_overlap e ctx ~settled (List.map fst checked) in
  (* Agda's [dropSameCandidates]: candidates after the first that give the
     same solution, or are incoherent, are dropped while they last. *)
  let survivors =
    match survivors with
    | first :: rest when relevant -> (
        match List.assq first !solutions with
        | Some solution ->
            let value = eval e ctx solution in
            let rec drop = function
              | other :: rest
                when incoherent other
                     ||
                     match List.assq other !solutions with
                     | Some other ->
                         Core.convertible e.core ctx.level value
                           (eval e ctx other)
                     | None -> false ->
                  drop rest
              | rest -> rest
            in
            first :: drop rest
        | None -> survivors)
    | _ -> survivors
  in
  match survivors with
  | [] ->
      fail e token (Printf.sprintf "no instance found for %s" (show e ctx goal))
  | candidate :: _ when (not relevant) || List.length survivors = 1 ->
      Found (commit e ctx token ~depth candidate goal)
  | _ ->
      Waiting
        (Printf.sprintf "ambiguous instances (%d candidates) for %s"
           (List.length survivors) (show e ctx goal))

and commit e ctx token ~depth candidate goal =
  Core.set_origin e.core token;
  let term, result, instances =
    instantiate e ctx ~fresh:(argument_meta e ctx token) candidate
  in
  unify e ctx token result goal;
  List.iter
    (fun ((binder : binder), domain, argument) ->
      let meta =
        if binder.irrelevant then Context.fresh_meta e.core ctx else argument
      in
      require e ctx token ~depth:(depth + 1) ~relevant:(not binder.irrelevant)
        (eval e ctx meta) domain)
    instances;
  term

(* Solve the metavariable [meta] of type [goal] by instance search now, or
   record the search to be repeated. *)
and require e ctx token ~depth ~relevant meta goal =
  let obligation =
    {
      instance_ctx = ctx;
      instance_token = token;
      instance_meta = meta;
      instance_goal = goal;
      (* In an irrelevant position the goal is irrelevant too. *)
      instance_relevant = relevant && e.erasing = 0;
      instance_depth = depth;
      instance_path = e.path;
      instance_tokens = e.tokens;
      instance_scope = e.scope;
      instance_scoped = e.scoped_instances;
      instance_erasing = e.erasing;
      instance_compile_time = e.compile_time;
      instance_reason = "";
    }
  in
  if e.instance_postponing > 0 || not (attempt e ~final:false obligation) then
    e.instance_obligations <- obligation :: e.instance_obligations

and attempt e ~final obligation =
  let ctx = obligation.instance_ctx in
  (* A metavariable that unification has solved is still searched for, and
     the solution must be what the search finds, as Agda's [findInstance]
     compares them. Irrelevant evidence is never compared. *)
  let unsolved () =
    match
      (Core.force e.core obligation.instance_meta, obligation.instance_meta)
    with
    | VFlex (found, _), VFlex (original, _) -> found = original
    | _ -> false
  in
  match
    search e ctx obligation.instance_token ~depth:obligation.instance_depth
      ~relevant:obligation.instance_relevant obligation.instance_goal
  with
  | exception Depth_exhausted message ->
      fail e obligation.instance_token message
  | Found term ->
      if obligation.instance_relevant || unsolved () then (
        Core.set_origin e.core obligation.instance_token;
        let found = eval e ctx term in
        match Core.equate e.core ctx.level obligation.instance_meta found with
        | () -> ()
        | exception Mismatch ->
            fail e obligation.instance_token
              (Printf.sprintf "%s !=< %s: the instance found for %s"
                 (show e ctx found)
                 (show e ctx obligation.instance_meta)
                 (show e ctx obligation.instance_goal)));
      true
  | Waiting reason ->
      if final then
        fail e obligation.instance_token
          ("unsolved instance constraint: " ^ reason)
      else (
        obligation.instance_reason <- reason;
        false)

(* Repeat the search where it was asked for, and carry back what it records. *)
let resolve_obligation e ~final obligation =
  let origin =
    {
      e with
      path = obligation.instance_path;
      tokens = obligation.instance_tokens;
      scope = obligation.instance_scope;
      scoped_instances = obligation.instance_scoped;
      erasing = obligation.instance_erasing;
      compile_time = obligation.instance_compile_time;
    }
  in
  let solved = attempt origin ~final obligation in
  e.obligations <- origin.obligations;
  e.instance_obligations <- origin.instance_obligations;
  solved

let resolve e ctx token ~irrelevant domain =
  if (not irrelevant) || e.generalizing = None then (
    Core.set_origin e.core token;
    let meta = Context.fresh_meta e.core ctx in
    require e ctx token ~depth:0 ~relevant:(not irrelevant) (eval e ctx meta)
      domain;
    meta)
  else
    match
      resolve_now e ctx token ~settled:false ~trail:[] ~irrelevant domain
    with
    | term -> term
    | exception Waiting_for_indices _ when irrelevant && e.generalizing = None
      ->
        (* Later operands and enclosing applications can fix the goal's index.
         The term is erased either way, but evidence is still required. *)
        e.erased_instances <-
          {
            erased_ctx = ctx;
            erased_token = token;
            erased_domain = domain;
            erased_path = e.path;
            erased_tokens = e.tokens;
            erased_scope = e.scope;
            erased_candidates = e.scoped_instances;
          }
          :: e.erased_instances;
        Def Core.erased
    | exception Waiting_for_indices message -> unsupported e token message

let verify_erased_instance e request =
  let origin =
    {
      e with
      path = request.erased_path;
      tokens = request.erased_tokens;
      scope = request.erased_scope;
      scoped_instances = request.erased_candidates;
    }
  in
  (match
     resolve_now origin request.erased_ctx request.erased_token ~settled:true
       ~trail:[] ~irrelevant:true request.erased_domain
   with
  | _ -> ()
  | exception Waiting_for_indices message ->
      unsupported origin request.erased_token message);
  e.obligations <- origin.obligations

(* Check an application with instance search postponed, then search for the
   instances it asked for, as Agda's [postponeInstanceConstraints] does. *)
let postponing e run =
  e.instance_postponing <- e.instance_postponing + 1;
  let result =
    Fun.protect run ~finally:(fun () ->
        e.instance_postponing <- e.instance_postponing - 1)
  in
  if e.instance_postponing = 0 then
    while Metas.settle_instances e do
      ()
    done;
  result
