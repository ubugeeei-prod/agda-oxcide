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

(* Registration follows checking the definition. Its result must be a
   datatype or record, reached through ordinary hidden parameters. *)
let register e token id =
  let rec result level type_ =
    Core.tick e.core;
    match Core.force e.core type_ with
    | VPi ({ visibility = Implicit; irrelevant = false; _ }, _, closure) ->
        result (level + 1)
          (Core.instantiate e.core closure (VRigid (level, [])))
    | VPi _ ->
        unsupported e token
          "instance candidates with explicit, irrelevant, or instance \
           parameters"
    | type_ -> (
        match target e type_ with
        | Some head -> head
        | None ->
            unsupported e token
              "an instance candidate without a datatype or record head")
  in
  let head = result 0 (Core.global e.core id).type_value in
  happened e (Interface.Instance { head; candidate = id })

let scoped_parameter (binder : binder) =
  (binder.visibility = Implicit && not binder.irrelevant)
  || (binder.visibility = Instance && binder.irrelevant)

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

let resolve e ctx token ~irrelevant domain =
  match resolve_now e ctx token ~settled:false ~trail:[] ~irrelevant domain with
  | term -> term
  | exception Waiting_for_indices _ when irrelevant && e.generalizing = None ->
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
