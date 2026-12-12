(* Rewrite rules, Agda's [Agda.TypeChecking.Rewriting]. [BUILTIN REWRITE]
   names a relation, and [REWRITE q] turns the type [Γ → rel us lhs rhs] of
   [q] into the rule [lhs ↦ rhs], which reduction then applies to stuck
   applications of the head of [lhs]. agx accepts the rules whose left-hand
   sides are first-order and refuses the rest; decision 0567
   records the fragment. Agda reports an illegal rule as a warning and
   ignores it. *)

open Core
open Session

let need_option e token =
  if not (Options.rewriting e.options) then
    fail e token
      "[NeedOptionRewriting] Option --rewriting needed to add and use rewrite \
       rules";
  (match Options.cubical e.options with
  | `None -> ()
  | `Full | `Erased -> unsupported e token "rewrite rules under Cubical Agda");
  if Options.prop e.options then
    unsupported e token "rewrite rules with --prop enabled"

(* A pragma names a definition by a possibly qualified name. *)
let resolve e name =
  match List.rev (String.split_on_char '.' name) with
  | [] -> None
  | last :: path ->
      Option.bind
        (Scope.find_module e.scope (List.rev path))
        (fun scope -> Scope.find scope last)

(* The telescope of a type: its binders and its codomain, with each binder
   instantiated by a fresh variable of the context. *)
let telescope e type_ =
  let rec walk ctx type_ =
    match Core.force e.core type_ with
    | VPi (binder, domain, closure) ->
        let variable = VRigid (ctx.Context.level, []) in
        walk
          (bind e ctx binder.name binder domain)
          (Core.instantiate e.core closure variable)
    | core -> (ctx, core)
  in
  walk (Context.empty ()) type_

let relation_problem e token name reason =
  fail e token
    ("[IncorrectTypeForRewriteRelation] " ^ name
   ^ " does not have the right type for a rewriting relation because " ^ reason
    )

(* Agda's [verifyBuiltinRewrite]: the relation takes at least two arguments,
   the last two visible, and its type ends in a sort. *)
let bind_relation e token name =
  need_option e token;
  let id =
    match resolve e name with
    | Some { entity = Global { id; _ }; _ } -> id
    | Some _ ->
        unsupported e token "a rewrite relation that is not a definition"
    | None -> fail e token ("not in scope: " ^ name)
  in
  let ctx, core = telescope e (Core.global e.core id).type_value in
  (match ctx.binders with
  | last :: before :: _ ->
      if last.visibility <> Explicit || before.visibility <> Explicit then
        relation_problem e token name
          "its two final arguments are not both visible."
  | _ -> relation_problem e token name "it should accept at least two arguments");
  (match core with
  | VSort _ -> ()
  | core ->
      relation_problem e token name
        ("its type does not end in a sort, but in " ^ show e ctx core));
  happened e (Interface.Rewrite_relation id)

exception Ignored

(* Whether Agda's [makeProjection] could make [id] projection-like: an
   argument after the first has a type that is a definition applied to
   exactly the arguments before it, in order. *)
let projection_like_candidate e id =
  let rec candidate count term =
    match term with
    | Pi (_, domain, body) ->
        (count > 0
        &&
        match spine_view [] domain with
        | Def _, arguments ->
            List.length arguments = count
            && List.for_all2
                 (fun argument index -> argument = Var index)
                 arguments
                 (List.init count (fun index -> count - 1 - index))
        | _ -> false)
        || candidate (count + 1) body
    | _ -> false
  in
  Options.projection_like e.options
  && (not (Ids.mem e.session.not_projection_like id))
  && candidate 0 (Core.global e.core id).type_

(* Agda's [instantiateFull]: a solved metavariable applied to arguments is
   replaced by its solution, with the application reduced. *)
let rec instantiate_metas e depth term =
  let under = instantiate_metas e in
  match term with
  | App _ | Meta _ -> (
      match spine_view [] term with
      | Meta meta, _ when Core.meta_solved e.core meta ->
          let env =
            List.init depth (fun index -> VRigid (depth - 1 - index, []))
          in
          Core.quote e.core depth (Core.eval e.core env term)
      | _ -> (
          match term with
          | App (fn, argument) -> App (under depth fn, under depth argument)
          | term -> term))
  | Var _ | Def _ | Con _ | Lit _ -> term
  | Lam (binder, body) -> Lam (binder, under (depth + 1) body)
  | Pi (binder, domain, body) ->
      Pi (binder, under depth domain, under (depth + 1) body)
  | Proj (record, field, projection) ->
      Proj (under depth record, field, projection)
  | Sort (Universe level) -> Sort (Universe (under depth level))
  | Sort (Proposition level) -> Sort (Proposition (under depth level))
  | Sort (Strict level) -> Sort (Strict (under depth level))
  | Sort _ -> term

let rec contains_meta = function
  | Meta _ -> true
  | Var _ | Def _ | Con _ | Lit _ -> false
  | Lam (_, body) -> contains_meta body
  | Pi (_, domain, body) -> contains_meta domain || contains_meta body
  | App (fn, argument) -> contains_meta fn || contains_meta argument
  | Proj (record, _, _) -> contains_meta record
  | Sort (Universe level | Proposition level | Strict level) ->
      contains_meta level
  | Sort _ -> false

(* The variables of a term below [depth] binders, as de Bruijn indices of
   the outermost context. *)
let free_variables depth term =
  let found = ref [] in
  let rec go under = function
    | Var index ->
        if index >= under && index - under < depth then
          let index = index - under in
          if not (List.mem index !found) then found := index :: !found
    | Def _ | Con _ | Meta _ | Lit _ -> ()
    | Lam (_, body) -> go (under + 1) body
    | Pi (_, domain, body) ->
        go under domain;
        go (under + 1) body
    | App (fn, argument) ->
        go under fn;
        go under argument
    | Proj (record, _, _) -> go under record
    | Sort (Universe level | Proposition level | Strict level) -> go under level
    | Sort _ -> ()
  in
  go 0 term;
  List.sort Int.compare !found

(* Agda's [patternFrom], restricted to first-order patterns. The type
   of each argument decides how it is matched: a variable at a function type
   stands for its eta-expansion, and a pattern at a record type with eta
   other than a variable or the constructor would match by projections. *)
let constructor_field_type core ~missing constructor parameters =
  List.fold_left
    (fun type_ parameter ->
      match Core.force core type_ with
      | VPi (_, _, closure) -> Core.instantiate core closure parameter
      | _ -> missing ())
    (Core.global core constructor).type_value parameters

let constructor_parameters core (info : Core.constructor) relation
    relation_spine =
  let rec lhs_type type_ arguments =
    match (Core.force core type_, arguments) with
    | VPi (_, domain, _), [ _; _ ] -> Some (Core.force core domain)
    | VPi (_, _, closure), argument :: rest ->
        lhs_type (Core.instantiate core closure argument) rest
    | _ -> None
  in
  match
    lhs_type (Core.global core relation).type_value
      (Core.arguments_of relation_spine)
  with
  | Some (VDef (data, spine))
    when data = info.datatype
         && List.for_all (function EApp _ -> true | EProj _ -> false) spine ->
      let parameters =
        List.filteri
          (fun index _ -> index < info.parameters)
          (Core.arguments_of spine)
      in
      if List.length parameters = info.parameters then Some parameters else None
  | _ -> None

let patterns e token ~bound head_type arguments =
  let core = e.core in
  let refuse feature = unsupported e token ("a rewrite rule " ^ feature) in
  (* Agda's [nonLinMatch] binds a variable at its first occurrence and
     compares each later one with that binding. *)
  let variable type_ level =
    if List.mem level !bound then
      let first_order =
        match type_ with
        | VDef (data, _) -> (
            match (Core.global core data).definition with
            | Datatype _ -> not (Core.eta_record core data)
            | _ -> false)
        | _ -> false
      in
      Rewrite_repeat (level, first_order)
    else (
      bound := level :: !bound;
      Rewrite_variable level)
  in
  let rec pattern type_ value =
    let type_ = Core.force core type_ in
    let value = Core.force core value in
    let waiting = function
      | VFlex _ -> true
      | VBlocked (_, _, blocker) -> blocker <> rigid
      | _ -> false
    in
    (* Agda's [abortIfBlocked]: a pattern is built from a stuck term. *)
    if waiting type_ || waiting value then
      refuse "whose left-hand side waits for a definition or metavariable";
    match (type_, value) with
    | _, VRigid (level, []) -> variable type_ level
    | VPi _, _ -> refuse "that matches a function"
    | _, VLit literal -> Rewrite_literal literal
    | _, VCon (constructor, fields) ->
        let info = Core.constructor_info core constructor in
        let parameters =
          match type_ with
          | VDef (data, spine) when data = info.datatype ->
              List.filteri
                (fun index _ -> index < info.parameters)
                (Core.arguments_of spine)
          | _ -> refuse "that matches a constructor at another type"
        in
        let constructor_type =
          constructor_field_type core constructor parameters ~missing:(fun () ->
              refuse "that matches a constructor with missing parameters")
        in
        Rewrite_application
          (constructor, applied constructor_type (List.rev fields))
    | VDef (data, _), (VDef (other, spine) | VBlocked (other, spine, _))
      when Core.eta_record core data && other <> erased ->
        ignore spine;
        refuse "that matches a record with eta by its projections"
    | _, (VDef (other, spine) | VBlocked (other, spine, _))
      when other <> erased
           && List.for_all (function EApp _ -> true | EProj _ -> false) spine ->
        Rewrite_application
          ( other,
            applied (Core.global core other).type_value
              (Core.arguments_of spine) )
    | _ -> refuse "with this left-hand side pattern"
  and applied type_ arguments =
    match arguments with
    | [] -> []
    | argument :: rest -> (
        match Core.force core type_ with
        | VPi (binder, domain, closure) ->
            if binder.irrelevant then
              refuse "that matches an irrelevant argument";
            let first = pattern domain argument in
            first :: applied (Core.instantiate core closure argument) rest
        | _ -> refuse "whose head has fewer arguments")
  in
  applied head_type arguments

(* Agda's [checkRewriteRule]: an illegal rule is reported as a warning and
   left out. *)
let check_rule e token written id =
  let core = e.core in
  let global = Core.global core id in
  let illegal warning message =
    warn e token warning message;
    raise Ignored
  in
  let not_legal reason =
    written ^ " is not a legal rewrite rule, since " ^ reason
  in
  (match global.definition with
  | Function { tree = None; _ } ->
      illegal RewriteBeforeFunctionDefinition
        ("Rewrite rule from function " ^ written
       ^ " cannot be added before the function definition")
  | _ -> ());
  (* Agda reports a rule whose head or right-hand side waits for the
     definition of another function of the same mutual block. *)
  if e.pending <> [] then
    unsupported e token "a rewrite rule while a definition is pending";
  let ctx, target = telescope e global.type_value in
  let size = ctx.level in
  let relations = Interface.rewrite_relations e.session.view in
  let relation, relation_spine =
    match target with
    | VDef (relation, (_ :: _ :: _ as spine))
      when List.mem relation relations
           && List.for_all (function EApp _ -> true | EProj _ -> false) spine ->
        (relation, spine)
    | _ ->
        illegal RewriteDoesNotTargetRewriteRelation
          (written ^ " does not target rewrite relation")
  in
  let count = List.length relation_spine in
  (* The rule's sides as written: the codomain below the telescope. *)
  let rec codomain depth = function
    | Pi (_, _, body) when depth < size -> codomain (depth + 1) body
    | term when depth = size -> term
    | _ -> unsupported e token "a rewrite rule whose telescope is computed"
  in
  let lhs, rhs =
    match spine_view [] (codomain 0 global.type_) with
    | Def written_relation, arguments
      when written_relation = relation && List.length arguments = count -> (
        match List.rev arguments with
        | rhs :: lhs :: _ -> (lhs, rhs)
        | _ -> raise (Internal "rewrite relation without two arguments"))
    | _ -> unsupported e token "a rewrite rule whose relation is computed"
  in
  let lhs = instantiate_metas e size lhs
  and rhs = instantiate_metas e size rhs in
  if contains_meta lhs || contains_meta rhs then
    unsupported e token "a rewrite rule with metavariables";
  let rec natural_literal = function
    | Lit (Nat _ | Wide_nat _) -> true
    | Con id -> id = core.nat_zero
    | App (Con id, argument) when id = core.nat_suc -> natural_literal argument
    | _ -> false
  in
  let written_head, written_arguments = spine_view [] lhs in
  let no_head () =
    illegal RewriteLHSNotDefinitionOrConstructor
      (not_legal
         "the left-hand side is neither a defined symbol nor a constructor")
  in
  let head, constructor =
    match written_head with
    | Def head -> (
        match (Core.global core head).definition with
        | Axiom -> (head, None)
        | Function _ ->
            if
              Ids.mem e.session.inline head
              || Session.copied_from e.session head >= 0
            then unsupported e token "a rewrite rule whose head is inlined";
            if projection_like_candidate e head then
              unsupported e token
                "a rewrite rule whose head may be projection-like";
            (head, None)
        | Datatype _ ->
            illegal RewriteHeadSymbolIsTypeConstructor
              (not_legal
                 ("the head symbol "
                 ^ short_name (Core.global core head).name
                 ^ " is a type constructor."))
        | Primitive _ -> unsupported e token "a rewrite rule for a primitive"
        | Constructor _ ->
            unsupported e token "a rewrite rule for a constructor")
    | Con _ when natural_literal lhs -> no_head ()
    | Con head ->
        let info = Core.constructor_info core head in
        if
          (Core.datatype_info core info.datatype).record
          || List.length written_arguments <> info.fields
        then unsupported e token "a rewrite rule for this constructor";
        (head, Some info)
    | _ -> no_head ()
  in
  let missing_parameters () =
    unsupported e token
      "a rewrite rule whose constructor parameters are not available"
  in
  let parameters =
    match constructor with
    | Some info when info.parameters > 0 -> (
        match constructor_parameters core info relation relation_spine with
        | Some parameters -> parameters
        | None -> missing_parameters ())
    | _ -> []
  in
  let parameter_levels =
    let rec distinct levels = function
      | [] -> levels
      | VRigid (level, []) :: rest
        when level >= 0 && level < size && not (List.mem level levels) ->
          distinct (level :: levels) rest
      | _ ->
          illegal RewriteConstructorParametersNotGeneral
            (not_legal
               ("the constructor parameters are not fully general:\n\
                \  Constructor: "
               ^ short_name (Core.global core head).name
               ^ "\n  Parameters: ["
               ^ String.concat ", " (List.map (show e ctx) parameters)
               ^ "]"))
    in
    distinct [] parameters
  in
  if
    List.exists
      (fun (rule : rewrite_rule) -> rule.proof = id)
      (Core.rewrite_rules_for core head)
  then
    illegal DuplicateRewriteRule
      ("Rewrite rule " ^ written ^ " has already been added");
  (* Agda's [checkNoLhsReduction]: the left-hand side must be stuck, with
     arguments convertible with those written. A clause can return another
     application of the head, as [g zero (g x zero)] reduces to [g x zero]. *)
  let value = Core.force core (eval e ctx lhs) in
  let reduces reduct =
    illegal RewriteLHSReduces
      (not_legal
         ("the left-hand side " ^ show_term e ctx lhs ^ " reduces to "
        ^ show e ctx reduct))
  in
  let arguments =
    match value with
    | (VDef (other, spine) | VBlocked (other, spine, _)) when other = head ->
        if List.exists (function EProj _ -> true | EApp _ -> false) spine then
          unsupported e token "a rewrite rule that matches a projection";
        Core.arguments_of spine
    | VCon (other, fields) when Option.is_some constructor && other = head ->
        List.rev fields
    | reduct -> reduces reduct
  in
  let written = List.map (eval e ctx) written_arguments in
  if
    List.compare_lengths written arguments <> 0
    || not
         (List.for_all2
            (fun written argument ->
              written == argument
              || Core.convertible core ctx.level written argument)
            written arguments)
  then reduces value;
  let bound = ref [] in
  let head_type =
    constructor_field_type core ~missing:missing_parameters head parameters
  in
  let patterns = patterns e token ~bound head_type written in
  if
    Option.is_some constructor && head <> core.nat_suc
    && not
         (List.for_all
            (function Rewrite_variable _ -> true | _ -> false)
            patterns)
  then
    unsupported e token
      "a rewrite rule with a constructor head and a non-variable pattern";
  (* A variable of the rule is a level of [ctx]; a term names it by its de
     Bruijn index. *)
  let names = Context.display ctx in
  let unbound indices =
    List.filter (fun index -> not (List.mem (size - 1 - index) !bound)) indices
  in
  let report indices =
    illegal RewriteVariablesNotBoundByLHS
      (not_legal
         ("the following variables are not bound by the left hand side: "
         ^ String.concat ", " (List.map (List.nth names) indices)))
  in
  (match unbound (free_variables size rhs) with
  | [] -> ()
  | indices -> report indices);
  (match
     unbound (List.init size Fun.id)
     |> List.filter (fun index ->
            not (List.mem (size - 1 - index) parameter_levels))
   with
  | [] -> ()
  | indices -> (
      match global.definition with
      | Function _ ->
          (* Agda requires only the arguments that the function uses. *)
          unsupported e token
            "a rewrite rule from a function with unused arguments"
      | _ -> report indices));
  (match List.filter (fun level -> List.mem level !bound) parameter_levels with
  | [] -> ()
  | repeated ->
      illegal RewriteVariablesBoundMoreThanOnce
        (not_legal
           ("the following parameters are bound more than once on the left \
             hand side: "
           ^ String.concat ", "
               (List.map
                  (fun level -> List.nth names (size - 1 - level))
                  repeated)
           ^ ". Perhaps you can use a postulate instead of a constructor as \
              the head symbol?")));
  {
    proof = id;
    head;
    uninvertible =
      String.starts_with ~prefix:(e.qualifier ^ ".")
        (Core.global core head).name;
    patterns;
    arity = List.length patterns;
    variables = size;
    rhs;
  }

(* A [REWRITE] pragma: Agda resolves its names when it checks scope, and
   [addRewriteRules] checks every rule before adding any of them, so no rule
   of the pragma rewrites another's left-hand side. *)
let add_rules e ctx token names =
  if names = [] then warn e token EmptyRewritePragma "Empty REWRITE pragma"
  else
    List.filter_map
      (fun name ->
        let not_a_rule () =
          warn e token NotARewriteRule
            (name
           ^ " is not a legal rewrite rule, since the left-hand side is \
              neither a defined symbol nor a constructor");
          None
        in
        if (not (String.contains name '.')) && Context.lookup ctx name >= 0 then
          not_a_rule ()
        else
          match resolve e name with
          | None ->
              warn e token NotInScope ("Not in scope: " ^ name);
              None
          | Some { entity = Global { id; _ }; _ }
          | Some { entity = Constructors [ { constructor = id; _ } ]; _ } -> (
              need_option e token;
              try Some (check_rule e token name id) with Ignored -> None)
          | Some { entity = Synonym _; _ } -> not_a_rule ()
          | Some _ -> unsupported e token ("a rewrite rule named " ^ name))
      names
    |> add_rewrite_rules e
