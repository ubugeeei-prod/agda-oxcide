open Core
open Context
open Session
open Patterns
open Indices

module Literal_cases = Map.MakePortable (struct
  type t = literal

  let compare = Core.compare_literals
end)

let require_literal_type e ctx slot literal token =
  let domain = slot_type ctx slot in
  match type_of e ctx (VLit literal) with
  | Some actual when Core.convertible e.core ctx.level domain actual -> ()
  | _ -> fail e token ("a literal pattern cannot match " ^ show e ctx domain)

let select_literal e (p : problem) slot literal =
  List.filter_map
    (fun row ->
      let rec retain remaining = function
        | [] -> Some { row with active = List.rev remaining }
        | (P_literal (expected, token), other) :: rest when slot = other ->
            require_literal_type e p.ctx slot expected token;
            if Core.equal_literals literal expected then retain remaining rest
            else None
        | pattern :: rest -> retain (pattern :: remaining) rest
      in
      Core.tick e.core;
      retain [] row.active)
    p.rows

(* Decompose constructor patterns against slots whose value is already a
   constructor: bind each field to a defined slot and drop rows that name
   another constructor. Returns the terms of the new slots in creation order. *)
(* Agda's rule for a match on an erased argument at run time: at most one
   case may be possible. Without K, the datatype must not be indexed, and
   unless it is a record with eta-equality, --erased-matches must be on. *)
let erased_match e ctx variable token data ~possible =
  let datatype = show e ctx (slot_type ctx variable) in
  let cannot tag reason =
    fail e token
      (Printf.sprintf
         "[SplitError.ErasedDatatype.%s] Cannot branch on erased argument of \
          datatype %s%s"
         tag datatype reason)
  in
  let info = Option.get (datatype_of e data) in
  if possible > 1 then cannot "SeveralConstructors" ""
  else if Options.without_k e.options then
    if info.indices > 0 then cannot "NoK" " because the K rule is turned off"
    else if
      (not (info.record && info.eta)) && not (Options.erased_matches e.options)
    then
      cannot "NoErasedMatches"
        " because the option --erased-matches is not active"

let erased_match_cases e (p : problem) variable token data cases =
  let possible =
    Array.fold_left
      (fun count (_, _, outcome) ->
        match outcome with
        | Refined _ -> count + 1
        | Excluded | Undecided _ -> count)
      0 cases
  in
  erased_match e p.ctx variable token data ~possible

let rec normalize e (p : problem) bounds =
  let found =
    List.find_map
      (fun row ->
        List.find_map
          (fun (pattern, slot) ->
            match pattern with
            | P_con (_, _, token) ->
                Option.map
                  (fun (constructor, fields) ->
                    (slot, constructor, fields, token))
                  (canonical e p.ctx slot)
            | _ -> None)
          row.active)
      p.rows
  in
  match found with
  | None -> (p, List.rev bounds)
  | Some (slot, constructor, fields, token) ->
      let info = constructor_of e constructor in
      (* A match on an erased argument has one case here. *)
      let erased_slot = (slot_binder p.ctx slot).erased && e.compile_time = 0 in
      if erased_slot then
        erased_match e p.ctx slot token info.datatype ~possible:1;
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
                (* A field that is a pattern variable is that variable at
                   its own type. Under with-abstraction the constructor
                   telescope still names the abstracted value, but the
                   variable's type does not. A field forced to an argument
                   keeps the type of its position. *)
                let domain =
                  match Core.force e.core field with
                  | VRigid (variable, [])
                    when slot_bound !ctx variable
                         && not
                              (List.exists
                                 (fun exposed ->
                                   exposed.exposed_slot = variable)
                                 p.exposed) ->
                      slot_type !ctx variable
                  | _ -> domain
                in
                let binder =
                  if erased_slot then { binder with erased = true } else binder
                in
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
            (* The field patterns take the place of the constructor pattern,
               so the next split is chosen from left to right as in Agda:
               the fields of an earlier argument come before a later one. *)
            let rec before earlier = function
              | (_, other) :: _ as rest when other = slot ->
                  (List.rev earlier, rest)
              | entry :: rest -> before (entry :: earlier) rest
              | [] -> (List.rev earlier, [])
            in
            let earlier, rest = before [] row.active in
            let here, later =
              List.partition (fun (_, other) -> other = slot) rest
            in
            Option.map (fun row -> { row with active = row.active @ later })
            @@ List.fold_left
                 (fun row (pattern, _) ->
                   match (row, pattern) with
                   | None, _ -> None
                   | Some row, P_con (ids, arguments, token) ->
                       if List.exists (Int.equal constructor) ids then (
                         warn_overloaded_constructor e token ids constructor;
                         (* A copy of the constructor fixes parameters. *)
                         Heads.check_fixed_parameters e p.ctx token
                           (Heads.fixed_parameters e p.ctx token constructor)
                           parameters;
                         Some
                           (List.fold_left absorb row
                              (List.combine
                                 (align e token binders arguments)
                                 slots)))
                       else None
                   | Some _, P_absurd _ -> None
                   | Some _, P_literal (literal, token) ->
                       require_literal_type e p.ctx slot literal token;
                       None
                   | Some row, _ -> Some row)
                 (Some { row with active = earlier })
                 here)
          p.rows
      in
      normalize e { p with ctx = !ctx; rows } !bounds

type binding_status = Visible | Shadowed | Repeated

let[@zero_alloc strict] rec bare_rigid_at index (env @ local) =
  match env with
  | VRigid (slot, []) :: _ when index = 0 -> slot
  | _ :: rest when index > 0 -> bare_rigid_at (index - 1) rest
  | _ -> -1

(* Ellipses retain the source tokens of the inherited patterns. Names
   written in the clause take precedence over those inherited from earlier
   clauses, regardless of how the auxiliary telescope orders their slots.
   Names inherited from an earlier abstraction yield to pattern variables. *)
let name_slots e (p : problem) (row : row) =
  let ctx = p.ctx in
  match row.bindings with
  | [] -> ctx
  | bindings ->
      let written : string or_null array = Array.make ctx.level Null in
      let clause = row.rhs.node.token in
      let[@zero_alloc strict] same_forced_variable left right =
        left <> right
        &&
        let from_left = bare_rigid_at (ctx.level - 1 - left) ctx.env in
        from_left >= 0
        && from_left = bare_rigid_at (ctx.level - 1 - right) ctx.env
      in
      let rec binding_status (binding : binding) = function
        | [] -> Visible
        | other :: rest
          when other != binding && String.equal binding.name other.name ->
            let inherited = List.memq binding p.inherited in
            let other_inherited = List.memq other p.inherited in
            if inherited <> other_inherited then
              if inherited then Shadowed else binding_status binding rest
            else if
              binding.token = other.token
              || (not inherited) && binding.token >= clause
                 && other.token >= clause
            then
              (* The constructor indices can force two slots to be the same
                 variable before checking the clause body. *)
              if same_forced_variable binding.slot other.slot then
                binding_status binding rest
              else Repeated
            else if other.token > binding.token then Shadowed
            else binding_status binding rest
        | _ :: rest -> binding_status binding rest
      in
      let[@zero_alloc] rec record last = function
        | [] -> #(last, Null)
        | binding :: rest -> (
            match binding_status binding bindings with
            | Shadowed -> record last rest
            | Repeated -> #(last, This binding)
            | Visible ->
                let index = ctx.level - 1 - binding.slot in
                written.(index) <- This binding.name;
                record (max last index) rest)
      in
      let last =
        match record (-1) bindings with
        | #(last, Null) -> last
        | #(_, This binding) ->
            fail e binding.token ("repeated pattern variable: " ^ binding.name)
      in
      (* Only the written prefix needs new list cells. The same replacements
         update lookup names and binders without changing telescope identity. *)
      let[@tail_mod_cons] rec names index original =
        if index > last then original
        else
          match original with
          | [] -> raise (Internal "missing context name")
          | name :: rest ->
              let name =
                match written.(index) with Null -> name | This name -> name
              in
              name :: names (index + 1) rest
      in
      let[@tail_mod_cons] rec binders index (original : binder list) =
        if index > last then original
        else
          match original with
          | [] -> raise (Internal "missing context binder")
          | binder :: rest ->
              let binder =
                match written.(index) with
                | Null -> binder
                | This name when String.equal name binder.name -> binder
                | This name -> { binder with name }
              in
              binder :: binders (index + 1) rest
      in
      let ctx = with_names ctx (names 0 ctx.names) in
      { ctx with binders = binders 0 ctx.binders }

(* Agda's check in [bindLHSVars]: a variable written in the clause whose type
   is a datatype, or a record that allows matching, with a constructor of the
   same name. The constructor is out of scope, or the variable would be a
   constructor pattern. An as-pattern name is not such a variable. *)
let shadowed_constructors e ctx (row : row) =
  let clause = row.rhs.node.token in
  List.iter
    (fun (binding : binding) ->
      if
        binding.token >= clause
        && Lex.kind e.tokens (binding.token + 1) <> Lex.At
      then
        let head =
          match Core.force e.core (slot_type ctx binding.slot) with
          | VDef (head, _) -> (
              match datatype_of e head with
              | Some _ -> Some head
              | None -> record_origin e head)
          | _ -> None
        in
        match
          Option.bind head (fun head ->
              Option.map (fun info -> (head, info)) (datatype_of e head))
        with
        | Some (head, info) when not (Ids.mem e.session.unmatchable head) ->
            Array.iter
              (fun constructor ->
                let name = (Core.global e.core constructor).name in
                if String.equal (Core.short_name name) binding.name then
                  (* Agda types the variable under the clause's own patterns.
                     A row that another clause's split reached may have a
                     datatype here only because of that split, which can only
                     refine the type. Agda's answer is then unknown. *)
                  if row.inexact then
                    undecided e binding.token PatternShadowsConstructor
                  else
                    warn e binding.token PatternShadowsConstructor
                      ("The pattern variable " ^ binding.name
                     ^ " has the same name as the constructor " ^ name))
              info.constructors
        | _ -> ())
    row.bindings

(* An absurd clause ends at its absurd pattern, before the patterns after it
   are bound. Agda still checks the variables among them. *)
let absurd_shadowing e ctx (row : row) token =
  shadowed_constructors e ctx row;
  let rec binds = function
    | P_var _ -> true
    | P_as (_, _, inner) -> binds inner
    | P_con (_, arguments, _) ->
        List.exists
          (fun (argument : arg_pattern) -> binds argument.pattern)
          arguments
    | P_wild | P_literal _ | P_dot _ | P_absurd _ -> false
  in
  if
    List.exists (fun (pattern, _) -> binds pattern) row.active
    || List.exists
         (fun (argument : arg_pattern) -> binds argument.pattern)
         row.rest
  then undecided e token PatternShadowsConstructor

(* Whether a pattern of a row at [slot] stands at the split [variable],
   directly or through a variable it was unified with. *)
let at_split e ctx variable slot =
  slot = variable
  ||
  match Core.force e.core (slot_value ctx slot) with
  | VRigid (other, []) -> other = variable
  | _ -> false

(* The rows of a branch of a split on [variable]. A row that has no
   constructor, literal, or dot pattern there is not exact in the branch
   (Agda's [isTrivialPattern] at the leaf). *)
let mark_inexact e ctx variable (rows : row list) =
  let at = at_split e ctx variable in
  List.map
    (fun (row : row) ->
      if
        row.inexact
        || List.exists (fun (_, slot) -> at slot) row.active
        || List.exists (fun (_, slot) -> at slot) row.dots
      then row
      else { row with inexact = true })
    rows

(* Agda's [CoverageNoExactSplit], for a clause used at a leaf where it is not
   exact. *)
let inexact_clause e (p : problem) (row : row) =
  let node = row.rhs.node in
  (* A clause of a pattern-matching lambda starts at its first pattern. *)
  let token =
    match node.patterns with
    | first :: _ when Lex.kind e.tokens node.token = Lex.Lambda -> first.origin
    | _ -> node.token
  in
  (* Agda reports the clauses of a definition together, once. *)
  let message =
    "Exact splitting is enabled, but the following clauses could not be \
     preserved as definitional equalities in the translation to a case tree\n\
     when checking the definition of "
    ^ Core.short_name (Core.global e.core p.owner).name
  in
  if
    row.inexact
    && not
         (List.exists
            (fun (report : Warnings.report) ->
              report.warning = CoverageNoExactSplit
              && String.equal report.message message)
            e.warnings)
  then warn e token CoverageNoExactSplit message

exception Undecided_split of int * string

(* Parameters and indices can change the level, but the sort keeps its kind. *)
let datatype_sort_is e data matches =
  let rec sort level type_ =
    match Core.force e.core type_ with
    | VPi (_, _, closure) ->
        sort (level + 1) (Core.instantiate e.core closure (VRigid (level, [])))
    | VSort sort -> matches sort
    | _ -> false
  in
  sort 0 (Core.global e.core data).type_value

let proposition_datatype e data =
  datatype_sort_is e data (function
    | VProposition _ | VProposition_omega _ -> true
    | _ -> false)

(* Agda builds an indexed transport clause when a split can solve its index
   by substitution. This recognizes one bare-variable equation in Set with
   a nullary constructor and a Set context after the solved variable. *)
let has_variable_index_transport e (p : problem) variable data cases =
  match (datatype_of e data, Core.force e.core (slot_type p.ctx variable)) with
  | Some { record = false; indices = 1; _ }, VDef (_, EApp index :: _)
    when datatype_sort_is e data (function VUniverse _ -> true | _ -> false)
    -> (
      match Core.force e.core index with
      | VRigid (index, []) when index < variable && slot_bound p.ctx index ->
          let rec in_set remaining = function
            | _ when remaining = 0 -> true
            | domain :: rest -> (
                Core.tick e.core;
                match
                  Option.map (Core.force e.core) (type_of e p.ctx domain)
                with
                | Some (VSort (VUniverse _)) -> in_set (remaining - 1) rest
                | _ -> false)
            | [] -> false
          in
          in_set (variable - index) (drop (p.ctx.level - variable) p.ctx.types)
          && Array.exists
               (function
                 | _, 0, Refined (ctx, _) -> not (slot_bound ctx index)
                 | _ -> false)
               cases
      | _ -> false)
  | _ -> false

(* The transport fills arguments after the split, including trailing
   arguments that the case compiler has yet to introduce. Agda's telescope
   filler refuses Prop and Propω even when the family of types is constant. *)
let check_prop_transport e (p : problem) (row : row) variable data cases =
  if
    Options.prop e.options
    && (Options.cubical_compatible e.options
       || Options.cubical e.options <> `None)
  then
    let prop_domain ctx domain =
      Core.tick e.core;
      match Option.map (Core.force e.core) (type_of e ctx domain) with
      | Some (VSort ((VProposition _ | VProposition_omega _) as sort)) ->
          Some (ctx, domain, sort)
      | _ -> None
    in
    let rec check_tail ctx type_ =
      match type_ with
      | VPi (binder, domain, closure) -> (
          match prop_domain ctx domain with
          | Some _ as found -> found
          | None -> (
              let body =
                Core.instantiate e.core closure (VRigid (ctx.level, []))
              in
              match Core.force e.core body with
              | VPi _ as tail -> check_tail (bind e ctx "" binder domain) tail
              | _ -> None))
      | _ -> None
    in
    let suffix = List.rev (take (p.ctx.level - variable - 1) p.ctx.types) in
    let proof =
      match List.find_map (prop_domain p.ctx) suffix with
      | Some _ as found -> found
      | None -> check_tail p.ctx (Core.force e.core p.target)
    in
    match proof with
    | Some (ctx, domain, sort)
      when has_variable_index_transport e p variable data cases ->
        let function_name = Core.short_name (Core.global e.core p.owner).name in
        fail e row.rhs.node.token
          ("cannot generate a transport clause for " ^ function_name
         ^ ": a later argument has type " ^ show e ctx domain ^ " in "
         ^ show e ctx (VSort sort))
    | _ -> ()

exception Unproved_branch

let matches_argument visibility name (argument : arg_pattern) =
  visibility = argument.visibility
  &&
  match argument.argument with
  | None -> true
  | Some written -> String.equal name written

(* An irrelevant constructor field is defined as the erased value rather
   than bound, so it has no variable to split. *)
let erased_field (p : problem) slot =
  (not (slot_bound p.ctx slot))
  && (slot_binder p.ctx slot).irrelevant
  &&
  match slot_value p.ctx slot with
  | VDef (erased, []) -> erased = Core.erased
  | _ -> false

let empty_argument e (p : problem) =
  let rec find slot =
    if slot >= p.ctx.level then None
    else if slot_bound p.ctx slot && uninhabited e p slot then
      match Core.force e.core (slot_type p.ctx slot) with
      | VDef (data, _) ->
          let info = Option.get (datatype_of e data) in
          Some
            (Split
               {
                 slot;
                 data;
                 branches =
                   Iarray.init (Array.length info.constructors) (fun _ -> None);
                 index_refinements = None;
               })
      | _ -> raise (Internal "empty slot type")
    else if erased_field p slot && uninhabited e p slot then
      (* An irrelevant field cannot be split, but its empty type still
         leaves no value for this case. *)
      Some Unreachable
    else find (slot + 1)
  in
  find p.flexible

(* How many further splits the proof of an empty case may nest below its
   first split. Each level tries every candidate variable, so the work is
   bounded by the candidates to this power. *)
let empty_proof_depth = 2

(* A source pattern may constrain an argument even when that clause was
   discarded in the current branch. Keep those positions as candidates for
   a refinement of the types of the remaining arguments.

   Upstream's [cover] tries the next blocking variable when a split leaves
   a case uncovered, so it may split a variable that a later column of the
   clauses constrains before an earlier one. agx checks the right-hand
   sides while it builds the tree, so it does not undo a split. It proves
   the uncovered case empty instead, by splitting the variables that the
   clauses constrain below the case. When a split leaves a constructor
   whose case is not empty yet, the fields that the clauses constrain
   through that constructor become candidates too, up to
   [empty_proof_depth] further splits. Any choice of split variable keeps
   coverage sound (decision 0467). *)
let prove_empty_branch e (p : problem) frontier discarded =
  let exception Covered_branch of tree in
  let origin = p.ctx.level in
  let following =
    List.rev (List.filter (fun slot -> slot.exposed_slot >= frontier) p.exposed)
  in
  let rec written exposed (patterns : arg_pattern list) =
    match (exposed, patterns) with
    | argument :: exposed, pattern :: rest
      when matches_argument argument.exposed_visibility argument.exposed_name
             pattern ->
        (pattern.pattern, argument.exposed_slot) :: written exposed rest
    | argument :: exposed, _ when argument.exposed_visibility <> Explicit ->
        Core.tick e.core;
        written exposed patterns
    | _ -> []
  in
  let constraints =
    List.concat_map
      (fun row ->
        Core.tick e.core;
        row.active @ written following row.rest)
      discarded
  in
  (* Decomposing a known constructor introduces aliases for its fields.
     A coverage split must use the original bound field. *)
  let source (p : problem) slot =
    match slot_value p.ctx slot with VRigid (source, []) -> source | _ -> slot
  in
  let rec stripped = function
    | P_as (_, _, inner) -> stripped inner
    | other -> other
  in
  (* The constraints on the fields of [constructor] when it is the value of
     [slot], which the clauses' patterns at [slot] give. *)
  let descend (p : problem) slot constructor fields constraints =
    let binders = lazy (field_binders e constructor) in
    List.fold_left
      (fun found (pattern, at) ->
        Core.tick e.core;
        match stripped pattern with
        | P_con (ids, arguments, token)
          when source p at = slot && List.exists (Int.equal constructor) ids
          -> (
            match align e token (Lazy.force binders) arguments with
            | patterns ->
                List.concat
                  (List.mapi
                     (fun index pattern ->
                       match stripped pattern with
                       | P_con _ when index < fields ->
                           [ (pattern, p.ctx.level + index) ]
                       | _ -> [])
                     patterns)
                @ found
            | exception Error _ -> found)
        | _ -> found)
      constraints constraints
  in
  let rec search depth (p : problem) constraints =
    let conditioned = Bitset.create ~capacity:(p.ctx.level - p.flexible) in
    List.iter
      (fun (pattern, slot) ->
        Core.tick e.core;
        match stripped pattern with
        | P_con _ ->
            let source = source p slot in
            if source >= p.flexible && source < p.ctx.level then
              Bitset.insert conditioned (source - p.flexible)
        | _ -> ())
      constraints;
    let split ~indexed slot =
      if (not (slot_bound p.ctx slot)) || (slot_binder p.ctx slot).irrelevant
      then None
      else
        match Core.force e.core (slot_type p.ctx slot) with
        | VDef (data, _) -> (
            match datatype_of e data with
            | Some { record = false; defined = true; indices; _ }
              when (not indexed) || indices > 0 -> (
                match constructor_cases e p slot with
                | Some (data, cases) -> (
                    (* As for a written split, a proof decides a value in Set
                       only when no constructor is left. *)
                    let restricted =
                      proposition_datatype e data
                      && not (proposition e p.ctx p.target)
                    in
                    let branch index =
                      let constructor, fields, outcome = cases.(index) in
                      Core.tick e.core;
                      match outcome with
                      | Excluded -> None
                      | Undecided _ -> raise Unproved_branch
                      | Refined _ when restricted -> raise Unproved_branch
                      | Refined (ctx, value) -> (
                          let ctx =
                            refine e ctx ~flexible:p.flexible slot value
                          in
                          let refined = { p with ctx } in
                          match empty_argument e refined with
                          | Some tree -> Some (fields, tree)
                          | None when depth > 0 -> (
                              match
                                search (depth - 1) refined
                                  (descend p slot constructor fields constraints)
                              with
                              | Some tree -> Some (fields, tree)
                              | None -> raise Unproved_branch)
                          | None -> raise Unproved_branch)
                    in
                    match Iarray.init (Array.length cases) branch with
                    | branches ->
                        Some
                          (Split
                             { slot; data; branches; index_refinements = None })
                    | exception Unproved_branch -> None)
                | None -> None)
            | _ -> None)
        | _ -> None
    in
    let try_dependency owner slot =
      Core.tick e.core;
      if
        slot >= p.flexible && slot < owner
        && Bitset.remove conditioned (slot - p.flexible)
      then
        match split ~indexed:false slot with
        | Some tree -> raise (Covered_branch tree)
        | None -> ()
    in
    let rec later_argument slot types bound =
      if slot > p.flexible then
        match (types, bound) with
        | type_ :: types, bound :: tail ->
            Core.tick e.core;
            if bound then
              iter_free_levels p.ctx.level (try_dependency slot)
                (quote e p.ctx type_);
            later_argument (slot - 1) types tail
        | _ -> raise (Internal "coverage context has inconsistent slots")
    in
    (* Splitting an indexed argument can also determine earlier variables
       used by a later argument, even when its value is never mentioned. *)
    let rec by_index slot =
      if slot >= p.ctx.level then None
      else if Bitset.contains conditioned (slot - p.flexible) then (
        Core.tick e.core;
        match split ~indexed:true slot with
        | Some _ as proof -> proof
        | None -> by_index (slot + 1))
      else by_index (slot + 1)
    in
    (* A field that an earlier step of this proof introduced follows the
       arguments whose types mention it. *)
    let rec introduced slot =
      if slot >= p.ctx.level then None
      else if slot >= origin && Bitset.contains conditioned (slot - p.flexible)
      then (
        Core.tick e.core;
        match split ~indexed:false slot with
        | Some _ as proof -> proof
        | None -> introduced (slot + 1))
      else introduced (slot + 1)
    in
    if not (Bitset.is_empty conditioned) then
      match later_argument (p.ctx.level - 1) p.ctx.types p.ctx.bound with
      | () -> (
          (* Only the first split may refine an indexed argument. Agda
             2.8.0 rejects a missing case whose emptiness needs a split of
             an indexed proof after splits of the variables in its indices
             (decision 0566). *)
          match
            if depth = empty_proof_depth then by_index p.flexible else None
          with
          | Some _ as proof -> proof
          | None -> introduced origin)
      | exception Covered_branch tree -> Some tree
    else None
  in
  search empty_proof_depth p constraints

(* Keep data shapes and variables determined by index equations on variables
   that were already in scope. Newly introduced fields have their own branch
   slots. *)
let index_refinements e (before : ctx) split (after : ctx) =
  let fields = after.level - before.level in
  (* Under --sized-types the successor of sizes is a constructor here, as
     in Agda's termination checker ([termToPattern]). *)
  let successor =
    match builtin e "SIZESUC" with
    | Some id when Options.sized_types e.options -> id
    | _ -> -1
  in
  let rec structural value =
    Core.tick e.core;
    match Core.force e.core value with
    | VLit (Nat _) | VRigid (_, []) -> true
    | VDef (id, [ EApp inner ]) when id = successor -> structural inner
    | VCon (id, args) -> (
        let constructor = constructor_of e id in
        match datatype_of e constructor.datatype with
        | Some { record = false; _ } ->
            List.length args = constructor.fields
            && List.for_all structural args
        | _ -> false)
    | _ -> false
  in
  let rec collect index found before_bound after_bound values =
    match (before_bound, after_bound, values) with
    | [], [], [] -> List.rev found
    | was_bound :: before, bound :: after_bound, value :: values ->
        Core.tick e.core;
        let found =
          if was_bound && (not bound) && index <> split then
            match Core.force e.core value with
            | (VLit (Nat _) | VCon _ | VDef _) as shape when structural shape ->
                (index, quote e after shape) :: found
            (* An index equation can also identify two variables. *)
            | VRigid (_, []) as alias -> (index, quote e after alias) :: found
            | _ -> found
          else found
        in
        collect (index + 1) found before after_bound values
    | _ -> raise (Internal "index refinement context")
  in
  let after_bound = drop fields after.bound in
  if after_bound == before.bound then []
  else collect fields [] before.bound after_bound (drop fields after.env)

let rec compile e (p : problem) =
  let normalized, bounds = normalize e p [] in
  let tree =
    match normalized.rows with
    | [] -> (
        match e.clause_mode with
        | (Partial owner | Absurd_rest owner) when owner = normalized.owner ->
            Unreachable
        | _ -> cover_missing e normalized normalized.ctx.level p.rows)
    | row :: _ -> compile_normal e normalized row
  in
  List.fold_right (fun term tree -> Bound (term, tree)) bounds tree

and cover_missing e p frontier discarded =
  match empty_argument e p with
  | Some tree -> tree
  | None -> (
      match Core.force e.core p.target with
      | VPi (binder, domain, closure) ->
          let slot = p.ctx.level in
          let ctx = bind e p.ctx "" binder domain in
          let target = Core.instantiate e.core closure (VRigid (slot, [])) in
          let exposed =
            {
              exposed_slot = slot;
              exposed_visibility = binder.visibility;
              exposed_name = binder.name;
            }
          in
          Bind
            (cover_missing e
               { p with ctx; target; exposed = exposed :: p.exposed }
               frontier discarded)
      | _ -> (
          let proof =
            match discarded with
            | [] -> None
            | _ -> prove_empty_branch e p frontier discarded
          in
          match proof with
          | Some tree -> tree
          | None ->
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

and compile_normal e p row =
  match row.active with
  | [] ->
      if row.rest <> [] then introduce e p row
      else
        let needs_hidden =
          (* Like upstream's [insertImplicitPatterns ExpandLast], a clause
             binds the hidden arguments that follow its last pattern, so
             its body cannot bind them again with a hidden lambda. *)
          row.trailing = As_written
          &&
          match Core.force e.core p.target with
          | VPi (binder, _, _) -> binder.visibility <> Explicit
          | _ -> false
        in
        if needs_hidden then introduce e p row else finish e p row
  | active ->
      (* Try another split when its refinements can settle an earlier
         one. A later constructor pattern can supply a constraint even
         when its argument has yet to be introduced. *)
      let rec attempt first = function
        | [] -> (
            match first with
            | Some (token, message) ->
                if
                  row.rest <> []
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
              | P_literal (_, token) -> (token, false)
              | P_absurd token -> (token, true)
              | _ -> (row.rhs.node.token, false)
            in
            if absurd then absurd_shadowing e p.ctx row token;
            match Core.force e.core (slot_value p.ctx slot) with
            | VRigid (variable, []) -> (
                match
                  match pattern with
                  | P_literal _ -> split_literal e p variable token
                  | _ -> split e p row variable absurd token
                with
                | tree -> tree
                | exception Undecided_split (token, message) ->
                    attempt
                      (if first = None then Some (token, message) else first)
                      rest)
            | VLit literal
              when match pattern with P_literal _ -> true | _ -> false ->
                compile e { p with rows = select_literal e p slot literal }
            | VDef _ when absurd && erased_field p slot -> (
                (* An irrelevant constructor field has no variable to split,
                   but an absurd pattern only needs its type to be empty.
                   Another split may still refine that type. *)
                match absurd_field e p row slot token with
                | tree -> tree
                | exception Undecided_split (token, message) ->
                    attempt
                      (if first = None then Some (token, message) else first)
                      rest)
            | other ->
                fail e token
                  ("cannot match on " ^ show e p.ctx other
                 ^ ": it is not a variable or a constructor"))
      in
      attempt None active

and split_literal e p variable token =
  (* Agda does not track the literals that a dot pattern excludes, so its
     exactness and reachability differ from this case tree there. *)
  if List.exists (fun (row : row) -> row.dots <> []) p.rows then (
    undecided e token CoverageNoExactSplit;
    undecided e token UnreachableClauses);
  if variable < p.flexible then
    fail e token
      "cannot match on a variable that is bound outside this definition";
  if (slot_binder p.ctx variable).irrelevant && e.erasing = 0 then
    fail e token "cannot match on an irrelevant argument";
  if (slot_binder p.ctx variable).erased && e.compile_time = 0 then
    unsupported e token "a match on an erased argument";
  let owns slot =
    slot = variable
    ||
    match slot_value p.ctx slot with
    | VRigid (other, []) -> other = variable
    | _ -> false
  in
  let rec key = function
    | [] -> None
    | (P_literal (literal, token), slot) :: rest ->
        Core.tick e.core;
        if owns slot then (
          require_literal_type e p.ctx slot literal token;
          Some literal)
        else key rest
    | _ :: rest ->
        Core.tick e.core;
        key rest
  in
  let cases = ref (Literal_cases.of_list []) and fallback = ref [] in
  List.iteri
    (fun index row ->
      Core.tick e.core;
      let entry = (index, row) in
      match key row.active with
      | None -> fallback := entry :: !fallback
      | Some literal ->
          cases :=
            Literal_cases.update literal
              (function
                | None -> Some [ entry ] | Some rows -> Some (entry :: rows))
              !cases)
    p.rows;
  let fallback = List.rev !fallback in
  let order (left, _) (right, _) =
    Core.tick e.core;
    Int.compare left right
  in
  let branch (literal, rows) =
    Core.tick e.core;
    let rows = List.map snd (List.merge order (List.rev rows) fallback) in
    let rows = mark_inexact e p.ctx variable rows in
    let ctx = refine e p.ctx ~flexible:p.flexible variable (VLit literal) in
    let target = refresh e ctx p.target in
    (literal, compile e { p with ctx; rows; target })
  in
  let cases =
    Iarray.of_list (List.map branch (Literal_cases.bindings !cases))
  in
  let fallback = compile e { p with rows = List.map snd fallback } in
  Split_literal { slot = variable; cases; fallback }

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
              when matches_argument binder.visibility binder.name pattern ->
                absorb { row with rest } (pattern.pattern, slot)
            | _ when binder.visibility <> Explicit -> row
            | [] -> (
                match row.trailing with
                | As_written | Let_binding ->
                    {
                      row with
                      trailing =
                        Forward { first_slot = slot; expected = p.target };
                    }
                | Forward _ -> row)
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
  | other -> (
      let token =
        match first.rest with
        | pattern :: _ -> pattern.origin
        | [] -> first.rhs.node.token
      in
      match path_type e other with
      | Some (_, family, x, y) -> path_slot e p token family x y
      | None ->
          fail e token
            ("too many arguments: the remaining type is " ^ show e p.ctx other))

(* A clause pattern beyond the arguments of a path type binds an interval
   variable, as upstream's interval patterns do. Every clause must bind it,
   and each body is checked against the endpoints. *)
and path_slot e p token family x y =
  let interval =
    match builtin e "INTERVAL" with
    | Some id -> VDef (id, [])
    | None -> raise (Internal "a path type without the interval")
  in
  let slot = p.ctx.level in
  let rows =
    List.map
      (fun (row : row) ->
        match row.rest with
        | pattern :: rest
          when pattern.visibility = Explicit && pattern.argument = None ->
            absorb { row with rest } (pattern.pattern, slot)
        | _ ->
            unsupported e token
              "a path defined by clauses that do not all bind its interval \
               variable")
      p.rows
  in
  let ctx = bind e p.ctx "" (Core.explicit "") interval in
  let exposed =
    { exposed_slot = slot; exposed_visibility = Explicit; exposed_name = "" }
  in
  Bind
    (compile e
       {
         p with
         ctx;
         target = Core.apply e.core family (VRigid (slot, []));
         rows;
         exposed = exposed :: p.exposed;
         boundaries = (slot, x, y) :: p.boundaries;
       })

(* The body of a clause that binds interval variables for a path is each
   endpoint of that path where the variable is the endpoint. *)
and check_boundaries e p ctx token term =
  List.iter
    (fun (slot, x, y) ->
      List.iter
        (fun (name, expected) ->
          let endpoint =
            match builtin e name with
            | Some id -> VDef (id, [])
            | None -> raise (Internal "a path type without its endpoints")
          in
          let at = refine e ctx ~flexible:slot slot endpoint in
          let actual = Core.eval e.core at.env term in
          (* The endpoint is a function of the arguments that later
             patterns bind. *)
          let later =
            List.filter_map
              (fun exposed ->
                if exposed.exposed_slot > slot then
                  Some (List.nth at.env (at.level - 1 - exposed.exposed_slot))
                else None)
              p.exposed
          in
          let expected =
            List.fold_right
              (fun argument fn -> Core.apply e.core fn argument)
              later (refresh e at expected)
          in
          Core.set_origin e.core token;
          try Core.equate e.core ctx.level actual expected
          with Mismatch ->
            fail e token
              (Printf.sprintf "%s != %s at the endpoint %s of the path"
                 (show e at actual) (show e at expected)
                 (if name = "IZERO" then "i0" else "i1")))
        [ ("IZERO", x); ("IONE", y) ])
    p.boundaries

(* Agda scope checks the right-hand side of an absurd clause, warns that it
   should be omitted, and ignores it. *)
and absurd_clause e p (row : row) token =
  let node = row.rhs.node in
  if
    node.where_ <> None || node.rewrites <> [] || node.using_ <> []
    || node.withs <> []
  then unsupported e token "an absurd clause with auxiliary declarations";
  match node.body with
  | None -> ()
  | Some body ->
      if Heads.scope_only e p.ctx (row_variables row) body then
        warn e body.first AbsurdPatternRequiresAbsentRHS
          "The right-hand side must be omitted if there is an absurd pattern, \
           () or {}, in the left-hand side."
      else
        unsupported e body.first
          "the right-hand side of an absurd clause in this form"

(* The names that the patterns of a clause bind, matched or not yet. *)
and row_variables (row : row) =
  let rec pattern names = function
    | P_var (name, _) -> name :: names
    | P_as (name, _, inner) -> pattern (name :: names) inner
    | P_con (_, arguments, _) -> List.fold_left argument names arguments
    | P_wild | P_literal _ | P_dot _ | P_absurd _ -> names
  and argument names (arg : arg_pattern) = pattern names arg.pattern in
  let names = List.map (fun (binding : binding) -> binding.name) row.bindings in
  let names =
    List.fold_left (fun names (p, _) -> pattern names p) names row.active
  in
  List.fold_left argument names row.rest

and absurd_field e p (row : row) slot token =
  absurd_clause e p row token;
  if not (uninhabited e p slot) then
    raise
      (Undecided_split
         ( token,
           "this pattern is not absurd: the type "
           ^ show e p.ctx (slot_type p.ctx slot)
           ^ " is not known to be empty" ));
  other_absurd_patterns e p row token;
  Unreachable

(* Agda checks every pattern of an absurd clause: each absurd pattern needs
   an empty type and each constructor pattern a possible case. The case tree
   closes the clause at its first absurd pattern, so continue the clause
   alone past that pattern, with its missing cases unreachable. Only a
   continuation that reaches the end marks the clause used, so a clause
   whose constructor patterns no case allows stays unreachable. *)
and other_absurd_patterns e p (row : row) token =
  let rec constrains = function
    | P_absurd absurd -> absurd <> token
    | P_con _ | P_literal _ -> true
    | P_as (_, _, pattern) -> constrains pattern
    | P_var _ | P_wild | P_dot _ -> false
  in
  if
    List.exists (fun (pattern, _) -> constrains pattern) row.active
    || List.exists
         (fun (argument : arg_pattern) -> constrains argument.pattern)
         row.rest
  then (
    let active =
      List.filter
        (fun (pattern, _) ->
          match pattern with P_absurd absurd -> absurd <> token | _ -> true)
        row.active
    in
    let outer = e.clause_mode in
    e.clause_mode <- Absurd_rest p.owner;
    Fun.protect
      ~finally:(fun () -> e.clause_mode <- outer)
      (fun () -> ignore (compile e { p with rows = [ { row with active } ] })))
  else row.rhs.node.used <- true

and split e p (row : row) variable absurd token =
  if absurd then absurd_clause e p row token;
  if variable < p.flexible then
    fail e token
      "cannot match on a variable that is bound outside this definition";
  (* Under an irrelevant field nothing is used relevantly, so an irrelevant
     argument may be matched there as any other. A proof follows the rule
     for Prop below instead. *)
  if
    (slot_binder p.ctx variable).irrelevant && (not absurd) && e.erasing = 0
    && not (proposition e p.ctx (slot_type p.ctx variable))
  then fail e token "cannot match on an irrelevant argument";
  let erased_scrutinee =
    (slot_binder p.ctx variable).erased && (not absurd) && e.compile_time = 0
  in
  match constructor_cases e p variable with
  | None when absurd && is_one_empty e (slot_type p.ctx variable) ->
      other_absurd_patterns e p row token;
      Unreachable
  | None -> (
      let message =
        "cannot match on a value of type "
        ^ show e p.ctx (slot_type p.ctx variable)
        ^ ": it is not a defined datatype"
      in
      (* A type that a stuck call computes, such as [Levels n], may become
         a datatype once another split refines [n]. *)
      match Core.force e.core (slot_type p.ctx variable) with
      | VBlocked _ | VFlex _ -> raise (Undecided_split (token, message))
      | _ -> fail e token message)
  | Some (data, _) when (Core.global e.core data).sealed ->
      fail e token
        ("cannot split on abstract data type "
        ^ Core.short_name (Core.global e.core data).name)
  | Some (data, _) when Ids.mem e.session.coinductive data ->
      fail e token "pattern matching on coinductive types is not allowed"
  | Some (data, _)
    when (not absurd)
         && (match datatype_of e data with
            | Some { record = true; _ } ->
                Ids.mem e.session.inductive_records data
            | _ -> true)
         && proposition_datatype e data
         && not (proposition e p.ctx p.target) ->
      (* As upstream: a proof can only decide another proof. Matching on
         its constructors for a value in Set would tell apart proofs that
         are all equal. An absurd pattern leaves no case to tell apart,
         and a record in Prop has only proofs to give, unless it is
         inductive. *)
      fail e token
        "cannot split on a datatype in Prop unless the target is in Prop"
  | Some (data, _) when (not absurd) && Ids.mem e.session.unmatchable data ->
      fail e token
        ("cannot match on the record "
        ^ Core.short_name (Core.global e.core data).name
        ^ ": it has no eta-equality and no pattern directive")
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
      if erased_scrutinee then erased_match_cases e p variable token data cases;
      let indexed =
        match datatype_of e data with
        | Some { indices; _ } -> indices > 0 && not absurd
        | None -> false
      in
      if indexed then check_prop_transport e p row variable data cases;
      let index_shapes = ref None in
      let remember ordinal (ctx : ctx) =
        match index_refinements e p.ctx (ctx.level - 1 - variable) ctx with
        | [] -> ()
        | facts ->
            let shapes =
              match !index_shapes with
              | Some shapes -> shapes
              | None ->
                  let shapes = Array.make (Array.length cases) [] in
                  index_shapes := Some shapes;
                  shapes
            in
            shapes.(ordinal) <- facts
      in
      let branches =
        Iarray.init (Array.length cases) (fun ordinal ->
            let _, fields, outcome = cases.(ordinal) in
            match outcome with
            | Excluded | Undecided _ -> None
            | Refined _ when absurd -> None
            | Refined (ctx, value) ->
                if indexed then remember ordinal ctx;
                (* What a match on an erased argument binds is erased too. *)
                let ctx =
                  if erased_scrutinee then Context.erase_from p.ctx.level ctx
                  else ctx
                in
                let ctx = refine e ctx ~flexible:p.flexible variable value in
                let target = refresh e ctx p.target in
                (* Agda splits a record with eta lazily. *)
                let rows =
                  match datatype_of e data with
                  | Some { record = true; eta = true; _ } -> p.rows
                  | _ -> mark_inexact e p.ctx variable p.rows
                in
                Some (fields, compile e { p with ctx; target; rows }))
      in
      if absurd then other_absurd_patterns e p row token;
      Split
        {
          slot = variable;
          data;
          branches;
          index_refinements = Option.map Iarray.of_array !index_shapes;
        }

and finish e p (row : row) =
  match e.clause_modules with
  | [] -> finish_clause e p row
  | modules ->
      let scope = e.scope in
      e.scope <-
        List.fold_right
          (fun (token, name, contents, _) scope ->
            if token < row.rhs.node.token then
              Scope.add_module scope [ name ] contents
            else scope)
          modules scope;
      let tree = finish_clause e p row in
      e.scope <- scope;
      tree

and finish_clause e p (row : row) =
  let ctx = name_slots e p row in
  shadowed_constructors e ctx row;
  inexact_clause e p row;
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
  let helper =
    match e.clause_mode with
    | Uses_clause_functions (owner, helpers) when owner = p.owner ->
        List.assoc_opt row.rhs.node.token helpers
    | _ -> None
  in
  match helper with
  | None -> finish_rhs e p ctx row
  | Some _ when p.boundaries <> [] ->
      unsupported e row.rhs.node.token
        "a clause function for a clause that binds an interval variable"
  | Some helper ->
      let rec used (node : node) =
        node.used <- true;
        List.iter used node.children
      in
      used row.rhs.node;
      let add term slot = App (term, Var (ctx.level - 1 - slot)) in
      let base = ref (Def helper) in
      for slot = 0 to p.flexible - 1 do
        base := add !base slot
      done;
      let call =
        List.fold_right
          (fun exposed call -> add call exposed.exposed_slot)
          p.exposed !base
      in
      if not (Kernel.verify e ctx call p.target) then
        fail e row.rhs.node.token
          "the checked clause does not have the branch's type";
      Body call

and finish_rhs e p ctx (row : row) =
  match row.trailing with
  | As_written | Let_binding -> body e p ctx row.rhs
  | Forward { first_slot; expected } ->
      (* The clause returns a function. Give its body the original result
         type and forward the slots that the case tree bound for other rows. *)
      let rec suffix slots = function
        | argument :: rest when argument.exposed_slot >= first_slot ->
            suffix (argument.exposed_slot :: slots) rest
        | prefix -> (slots, prefix)
      in
      let slots, exposed = suffix [] p.exposed in
      let target = refresh e ctx expected in
      let[@tail_mod_cons] rec forward level = function
        | Body term ->
            let apply term slot = App (term, Var (level - 1 - slot)) in
            Body (List.fold_left apply term slots)
        | Bound (term, next) -> Bound (term, forward (level + 1) next)
        | _ -> raise (Internal "clause body introduced a case split")
      in
      forward ctx.level (body e { p with target; exposed } ctx row.rhs)

and body e p ctx (rhs : rhs) =
  if p.boundaries <> [] && (rhs.rewrites <> [] || rhs.node.withs <> []) then
    unsupported e rhs.node.token
      "rewrite or with in a clause that binds an interval variable for a path";
  match rhs.rewrites with
  | equation :: rest ->
      e.hooks.rewriting e p ctx equation { rhs with rewrites = rest }
  | [] when rhs.node.using_ = [] -> finish_body e p ctx rhs
  | [] ->
      let names = ref (Scope.no_names ()) in
      let binding (ctx, definitions) (pattern, expression) =
        let term, type_ = Expression.infer e ctx expression in
        let term, type_ = Heads.insert_implicit e ctx term type_ in
        Metas.settle e;
        let tree =
          Operators.tree_of ~sections:false ~constructors:true e ctx pattern
        in
        let value = eval e ctx term in
        let base = define e ctx "" (Core.explicit "") type_ value in
        let current = ref base in
        let definitions = ref (term :: definitions) in
        let seen = ref (Spellings.of_list []) in
        let rec rebase offset = function
          | Var 0 -> Var offset
          | Proj (value, field, projection) ->
              Proj (rebase offset value, field, projection)
          | _ -> raise (Internal "using projection")
        in
        Binders.visit_pattern
          ~irrelevant_error:
            (Some "an irrelevant record field in a using binding") e base tree
          (Var 0) type_ (fun token name _ term type_ ->
            (* An instance field that is not written binds no name. *)
            if name <> "" then (
              if Spellings.mem name !seen then
                fail e token ("repeated pattern variable: " ^ name);
              seen := Spellings.add name !seen;
              names := Scope.Names.add name token !names;
              let term = rebase (!current.level - base.level) term in
              let value = eval e !current term in
              current := define e !current name (Core.explicit name) type_ value;
              definitions := term :: !definitions));
        (!current, !definitions)
      in
      let ctx, definitions = List.fold_left binding (ctx, []) rhs.node.using_ in
      let inline_names =
        rhs.inline_names
        |> List.filter (fun (name, _) -> not (Scope.Names.mem name !names))
        |> Scope.Names.fold
             (fun name token captures -> (name, token) :: captures)
             !names
      in
      let tree = finish_body e p ctx { rhs with inline_names } in
      List.fold_left (fun tree term -> Bound (term, tree)) tree definitions

and finish_body e p ctx (rhs : rhs) =
  let node = rhs.node in
  if node.withs <> [] then (
    (* An inline continuation carries a where block to the final match. Over
       an ordinary with, the block scopes over the with-expressions only. *)
    (match node.where_ with
    | None | Some (Parse.Local_where _) -> ()
    | Some (Parse.Named_where _) ->
        unsupported e node.token "a named where module on a with clause");
    e.hooks.with_abstraction e p ctx rhs)
  else (
    node.used <- true;
    match node.body with
    | None when match e.clause_mode with Absurd_rest _ -> true | _ -> false ->
        Unreachable
    | None ->
        fail e node.token
          "this clause has no right-hand side and no absurd pattern"
    | Some expr -> (
        let leaf ctx =
          let term = Expression.check e ctx expr p.target in
          check_boundaries e p ctx expr.first term;
          Body term
        in
        match node.where_ with
        | None -> leaf ctx
        | Some (Parse.Local_where declarations) ->
            e.hooks.local_block e ctx declarations leaf
        | Some (Parse.Named_where module_) ->
            let owner = Core.global e.core p.owner in
            let public =
              match Scope.find e.exports (Core.short_name owner.name) with
              | Some { entity = Global { id; _ }; _ } -> id = p.owner
              | _ -> false
            in
            e.hooks.named_where e ~public ~defer_export:true ~outer:p.flexible
              ctx module_ leaf))
