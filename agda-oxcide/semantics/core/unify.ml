open Term
open Eval

(* Renamings map variables to positions; compare their keys as integers. *)
let rec position key = function
  | [] -> None
  | (other, found) :: rest ->
      if Int.equal other key then Some found else position key rest

let mapped key map = List.exists (fun (other, _) -> Int.equal other key) map

let rec same st level left right =
  let depth = st.depth in
  try
    unify st false level left right;
    true
  with Mismatch ->
    st.depth <- depth;
    false

and postpone st solving level left right =
  if solving then
    st.postponed <- { level; left; right; origin = st.origin } :: st.postponed
  else raise Mismatch

and unify st solving level left right =
  if left != right then (
    tick st;
    enter st;
    (match (force st left, force st right) with
    | VLam (_, left), VLam (_, right) ->
        let fresh = VRigid (level, []) in
        unify st solving (level + 1)
          (instantiate st left fresh)
          (instantiate st right fresh)
    | VLam (_, closure), other ->
        let fresh = VRigid (level, []) in
        unify st solving (level + 1)
          (instantiate st closure fresh)
          (apply st other fresh)
    | other, VLam (_, closure) ->
        let fresh = VRigid (level, []) in
        unify st solving (level + 1) (apply st other fresh)
          (instantiate st closure fresh)
    | ( VPi (left_binder, left_domain, left),
        VPi (right_binder, right_domain, right) ) ->
        if
          left_binder.visibility <> right_binder.visibility
          || left_binder.irrelevant <> right_binder.irrelevant
        then raise Mismatch;
        unify st solving level left_domain right_domain;
        let fresh = VRigid (level, []) in
        unify st solving (level + 1)
          (instantiate st left fresh)
          (instantiate st right fresh)
    | VSort left, VSort right -> unify_sort st solving level left right
    | (VLevel _ as left), right | left, (VLevel _ as right) ->
        unify_level st solving level left right
    | VLit left, VLit right -> if left <> right then raise Mismatch
    | VLit (Nat number), VCon (constructor, [ argument ])
      when constructor = st.nat_suc ->
        if number = 0 then raise Mismatch;
        unify st solving level (VLit (Nat (number - 1))) argument
    | VCon (constructor, [ argument ]), VLit (Nat number)
      when constructor = st.nat_suc ->
        if number = 0 then raise Mismatch;
        unify st solving level argument (VLit (Nat (number - 1)))
    | VLit (Nat number), VCon (constructor, [])
    | VCon (constructor, []), VLit (Nat number)
      when constructor = st.nat_zero ->
        if number <> 0 then raise Mismatch
    | VCon (left, left_fields), VCon (right, right_fields) ->
        if left <> right then raise Mismatch;
        unify_values st solving level left_fields right_fields
    | VRigid (left, left_spine), VRigid (right, right_spine) ->
        if left <> right then raise Mismatch;
        unify_spine st solving level left_spine right_spine
    | VFlex (left_meta, left_spine), VFlex (right_meta, right_spine) ->
        if left_meta = right_meta then (
          if not (same_spine st level left_spine right_spine) then
            postpone st solving level left right)
        else if not solving then raise Mismatch
        else if
          (* Either side may be the one whose scope contains the other; a
             metavariable that is kept is tried last, and of two that are
             kept the older. *)
          not
            (if
               st.metas.(left_meta).kept
               && ((not st.metas.(right_meta).kept) || right_meta > left_meta)
             then
               assign st level right_meta right_spine (force st left)
               || assign st level left_meta left_spine (force st right)
             else
               assign st level left_meta left_spine (force st right)
               || assign st level right_meta right_spine (force st left))
        then postpone st true level left right
    | VFlex (meta, spine), other ->
        if not solving then raise Mismatch;
        solve st level meta spine other left right
    | other, VFlex (meta, spine) ->
        if not solving then raise Mismatch;
        solve st level meta spine other left right
    | VCon (constructor, fields), other
      when eta_record st (constructor_info st constructor).datatype ->
        unify_eta st solving level constructor fields other true
    | other, VCon (constructor, fields)
      when eta_record st (constructor_info st constructor).datatype ->
        unify_eta st solving level constructor fields other false
    | ( VBlocked (left_id, left_spine, left_blocker),
        VBlocked (right_id, right_spine, right_blocker) )
      when left_id = right_id ->
        if left_blocker = rigid && right_blocker = rigid then
          unify_spine st solving level left_spine right_spine
        else if
          (* One side waits for a metavariable, the other is stuck for
             good. If no clause of the function can give a stuck term, the
             first can only equal the second by being the same application.
             Upstream calls this comparing an application of an injective
             function. *)
          solving
          && (left_blocker = rigid || right_blocker = rigid)
          && constructor_headed st left_id
        then unify_spine st solving level left_spine right_spine
        else if not (same_spine st level left_spine right_spine) then
          postpone st solving level left right
    | VBlocked (_, _, blocker), _ when blocker <> rigid ->
        postpone st solving level left right
    | _, VBlocked (_, _, blocker) when blocker <> rigid ->
        postpone st solving level left right
    | VDef (left, left_spine), VDef (right, right_spine) ->
        if left <> right then raise Mismatch;
        unify_spine st solving level left_spine right_spine
    | _ -> raise Mismatch);
    st.depth <- st.depth - 1)

(* Whether every clause of a function gives a value whose head is known: a
   constructor, a datatype, a postulate, a function type, a sort, or a
   literal. Such a function never reduces to a stuck term. *)
and constructor_headed st id =
  let rec leaves tree env size =
    match tree with
    | Body body -> (
        match force st (eval st env body) with
        | VCon _ | VLit _ | VPi _ | VSort _ -> true
        | VDef (head, _) -> (
            head <> erased
            &&
            match (global st head).definition with
            | Datatype _ | Axiom -> true
            | _ -> false)
        | _ -> false)
    | Bind rest -> leaves rest (VRigid (size, []) :: env) (size + 1)
    | Bound (term, rest) -> leaves rest (eval st env term :: env) (size + 1)
    | Unreachable -> true
    | Split { branches; _ } ->
        Array.for_all
          (function
            | None -> true
            | Some (count, subtree) ->
                let fields =
                  List.init count (fun index ->
                      VRigid (size + count - 1 - index, []))
                in
                leaves subtree (fields @ env) (size + count))
          branches
  in
  match (global st id).definition with
  | Function { tree = Some tree; builtin = None; _ } -> leaves tree [] 0
  | _ -> false

and unify_eta st solving level constructor fields other constructor_left =
  let info = datatype_info st (constructor_info st constructor).datatype in
  let count = List.length fields in
  List.iteri
    (fun position field ->
      let index = count - 1 - position in
      (* An irrelevant field is the same whatever it holds. *)
      if not (irrelevant_field info index) then
        let projected = project st other index info.projections.(index) in
        if constructor_left then unify st solving level field projected
        else unify st solving level projected field)
    fields

and same_spine st level left right =
  let depth = st.depth in
  try
    unify_spine st false level left right;
    true
  with Mismatch ->
    st.depth <- depth;
    false

and unify_values st solving level left right =
  match (left, right) with
  | [], [] -> ()
  | left :: left_rest, right :: right_rest ->
      unify_values st solving level left_rest right_rest;
      unify st solving level left right
  | _ -> raise Mismatch

and unify_spine st solving level left right =
  match (left, right) with
  | [], [] -> ()
  | EApp left :: left_rest, EApp right :: right_rest ->
      unify_spine st solving level left_rest right_rest;
      unify st solving level left right
  | EProj (left, _) :: left_rest, EProj (right, _) :: right_rest ->
      if left <> right then raise Mismatch;
      unify_spine st solving level left_rest right_rest
  | _ -> raise Mismatch

and unify_sort st solving level left right =
  match (left, right) with
  | VUniverse left, VUniverse right | VProposition left, VProposition right ->
      unify st solving level left right
  | VOmega left, VOmega right -> if left <> right then raise Mismatch
  | _ -> raise Mismatch

and level_equal st level (left_constant, left_atoms)
    (right_constant, right_atoms) =
  left_constant = right_constant
  && List.length left_atoms = List.length right_atoms
  && List.for_all
       (fun (atom, offset) ->
         List.exists
           (fun (other, other_offset) ->
             offset = other_offset && same st level atom other)
           right_atoms)
       left_atoms

and unify_level st solving level left right =
  let left_view = level_view st left in
  let right_view = level_view st right in
  if not (level_equal st level left_view right_view) then
    let flexible (atom, _) =
      match force st atom with
      | VFlex _ -> true
      | VBlocked (_, _, blocker) -> blocker <> rigid
      | _ -> false
    in
    let has_flexible (_, atoms) = List.exists flexible atoms in
    (* [meta + offset = other] has the solution [other - offset] when every
       component of the other level is at least [offset]. *)
    let subtract (constant, atoms) offset =
      if
        List.for_all (fun (_, existing) -> existing >= offset) atoms
        && (constant >= offset || (constant = 0 && atoms <> []))
      then
        Some
          (level_make
             (max 0 (constant - offset))
             (List.map
                (fun (atom, existing) -> (atom, existing - offset))
                atoms))
      else None
    in
    let assign (constant, atoms) other =
      match atoms with
      | [ (atom, offset) ] when constant = 0 || constant <= offset -> (
          match force st atom with
          | VFlex (meta, spine) -> (
              match subtract other offset with
              | Some value ->
                  solve st level meta spine value left right;
                  true
              | None -> false)
          | _ -> false)
      | _ -> false
    in
    let all_zero (constant, atoms) =
      constant = 0
      && List.for_all (fun (_, offset) -> offset = 0) atoms
      && List.for_all flexible atoms
    in
    if not solving then raise Mismatch
    else if assign left_view right_view then ()
    else if assign right_view left_view then ()
    else if right_view = (0, []) && all_zero left_view then
      List.iter
        (fun (atom, _) -> unify st solving level atom zero_level)
        (snd left_view)
    else if left_view = (0, []) && all_zero right_view then
      List.iter
        (fun (atom, _) -> unify st solving level atom zero_level)
        (snd right_view)
    else if has_flexible left_view || has_flexible right_view then
      postpone st solving level left right
    else raise Mismatch

(* The arguments of a pattern are distinct variables. A projection of a
   variable counts as a variable of its own, [fst p] and [snd p] being as
   good as two variables, provided [p] itself is not also an argument. Such a
   pair is kept in the map under a negative key. *)
and projected_key variable field = -(1 + field + (4096 * variable))
and repeated = -1

(* The key under which a frozen metavariable that is an argument is kept:
   below every key of a variable or of a projection. *)
and frozen_key meta = min_int + meta

and invert st spine =
  match spine with
  | [] -> Some (0, [])
  | EApp argument :: rest -> (
      match invert st rest with
      | None -> None
      | Some (domain, map) -> (
          let projected variable =
            List.exists
              (fun (key, _) -> key < 0 && (-key - 1) / 4096 = variable)
              map
          in
          match force st argument with
          | VRigid (variable, [])
            when (not (mapped variable map)) && not (projected variable) ->
              Some (domain + 1, (variable, domain) :: map)
          | VFlex (frozen, _)
            when st.metas.(frozen).frozen
                 && not (List.mem_assoc (frozen_key frozen) map) ->
              (* A frozen metavariable is a fixed unknown: as an argument it
                 is as good as a variable. *)
              Some (domain + 1, (frozen_key frozen, domain) :: map)
          | VRigid (variable, []) when not (projected variable) ->
              (* The same variable again. Which of its positions a solution
                 would mean cannot be told, so it may not mention the
                 variable at all; then the positions do not matter. *)
              Some (domain + 1, (variable, repeated) :: map)
          | VRigid (variable, [ EProj (field, _) ])
            when field < 4096
                 && (not (mapped variable map))
                 && not (mapped (projected_key variable field) map) ->
              Some (domain + 1, (projected_key variable field, domain) :: map)
          | _ -> None))
  | EProj _ :: _ -> None

and solve st level meta spine value left right =
  if not (assign st level meta spine value) then (
    prune st level meta spine value;
    postpone st true level left right)

(* [?m x … x … = t] where [t] mentions the repeated [x] has no one solution.
   What can be said is that a solution has no use for an argument whose
   variable [t] does not mention, and the metavariable is restricted to the
   others: [?m := λ … . ?n (those kept)]. Another equation on [?m] may then
   be a pattern: of [?g … x y x = f x] and [?g … x y y = f y], the first
   drops [y] and the second then reads [?n f x y = f y]. Upstream prunes in
   the same case, and not without it. *)
and prune st level meta spine value =
  let variables =
    List.map
      (function
        | EApp argument -> (
            match force st argument with
            | VRigid (variable, []) -> variable
            | _ -> -1)
        | EProj _ -> -1)
      spine
  in
  let rec repeated = function
    | [] -> false
    | variable :: rest -> List.mem variable rest || repeated rest
  in
  if
    (not st.metas.(meta).frozen)
    && (not (List.mem (-1) variables))
    && repeated variables
  then
    let mentioned = free_variables level (quote st level value) in
    (* The spine is innermost first; the solution binds outermost first. *)
    let arguments = List.rev variables in
    let count = List.length arguments in
    if List.exists (fun variable -> not (List.mem variable mentioned)) arguments
    then (
      let origin = st.origin in
      st.origin <- st.metas.(meta).origin;
      let restricted = fresh_meta st in
      st.origin <- origin;
      let body, _ =
        List.fold_left
          (fun (body, position) variable ->
            ( (if List.mem variable mentioned then
                 App (body, Var (count - 1 - position))
               else body),
              position + 1 ))
          (Meta restricted, 0) arguments
      in
      let rec wrap count term =
        if count = 0 then term else wrap (count - 1) (Lam (explicit "x", term))
      in
      st.metas.(meta).solution <- Some (eval st [] (wrap count body));
      st.solved <- st.solved + 1)

(* The variables of a context of [level] slots that a term mentions. *)
and free_variables level term =
  let rec go depth found = function
    | Var index ->
        if index >= depth then
          let variable = level - 1 - (index - depth) in
          if List.mem variable found then found else variable :: found
        else found
    | Def _ | Con _ | Meta _ | Lit _ -> found
    | Lam (_, body) -> go (depth + 1) found body
    | Pi (_, domain, body) -> go (depth + 1) (go depth found domain) body
    | App (fn, argument) -> go depth (go depth found fn) argument
    | Proj (record, _, _) -> go depth found record
    | Sort (Universe level | Proposition level) -> go depth found level
    | Sort (Omega _) -> found
  in
  go 0 [] term

(* Solve [meta spine := value] when the spine is a pattern and the value stays
   within the metavariable's scope. *)
and assign st level meta spine value =
  match invert st spine with
  | None -> false
  | Some _ when st.metas.(meta).frozen -> false
  | Some (domain, map) -> (
      let depth = st.depth in
      match rename st meta domain level map value with
      | exception Exit ->
          st.depth <- depth;
          false
      | body ->
          let rec wrap count term =
            if count = 0 then term
            else wrap (count - 1) (Lam (explicit "x", term))
          in
          st.metas.(meta).solution <- Some (eval st [] (wrap domain body));
          st.solved <- st.solved + 1;
          true)

(* Quote [value] from a context of [codomain] variables into the body of a
   solution with [domain] parameters. [Exit] reports an escaping variable. *)
and rename st meta domain codomain map value =
  enter st;
  let term =
    match force st value with
    | VRigid (variable, spine) -> (
        match position variable map with
        | Some position when position = repeated -> raise Exit
        | Some position ->
            rename_spine st meta domain codomain map
              (Var (domain - position - 1))
              spine
        | None -> (
            (* Not an argument itself, but perhaps its projection is: the
               innermost elimination is the last of the spine. *)
            match List.rev spine with
            | EProj (field, _) :: outer when field < 4096 -> (
                match position (projected_key variable field) map with
                | Some position ->
                    rename_spine st meta domain codomain map
                      (Var (domain - position - 1))
                      (List.rev outer)
                | None -> raise Exit)
            | _ -> raise Exit))
    | VFlex (other, spine) -> (
        if other = meta then raise Mismatch;
        match
          if st.metas.(other).frozen then List.assoc_opt (frozen_key other) map
          else None
        with
        | Some position -> Var (domain - position - 1)
        | None -> rename_spine st meta domain codomain map (Meta other) spine)
    | VDef (id, spine) | VBlocked (id, spine, _) ->
        rename_spine st meta domain codomain map (Def id) spine
    | VCon (constructor, fields) ->
        List.fold_right
          (fun field head ->
            App (head, rename st meta domain codomain map field))
          fields (Con constructor)
    | VLam (binder, closure) ->
        Lam
          ( binder,
            rename st meta (domain + 1) (codomain + 1)
              ((codomain, domain) :: map)
              (instantiate st closure (VRigid (codomain, []))) )
    | VPi (binder, type_, closure) ->
        Pi
          ( binder,
            rename st meta domain codomain map type_,
            rename st meta (domain + 1) (codomain + 1)
              ((codomain, domain) :: map)
              (instantiate st closure (VRigid (codomain, []))) )
    | VSort (VUniverse level) ->
        Sort (Universe (rename st meta domain codomain map level))
    | VSort (VProposition level) ->
        Sort (Proposition (rename st meta domain codomain map level))
    | VSort (VOmega level) -> Sort (Omega level)
    | VLit literal -> Lit literal
    | VLevel (constant, atoms) ->
        level_term constant
          (List.map
             (fun (atom, offset) ->
               (rename st meta domain codomain map atom, offset))
             atoms)
  in
  st.depth <- st.depth - 1;
  term

and rename_spine st meta domain codomain map head spine =
  match spine with
  | [] -> head
  | EApp argument :: rest ->
      let fn = rename_spine st meta domain codomain map head rest in
      App (fn, rename st meta domain codomain map argument)
  | EProj (field, projection) :: rest ->
      Proj
        (rename_spine st meta domain codomain map head rest, field, projection)

let convertible st level left right = same st level left right

let equate st level left right =
  let depth = st.depth in
  try unify st true level left right
  with Mismatch ->
    st.depth <- depth;
    raise Mismatch

(* Retry postponed equations until none makes progress. A definite failure
   returns the offending equation; undecided ones stay postponed. *)
let retry st =
  let failed = ref None in
  let progress = ref true in
  while !progress && !failed = None && st.postponed <> [] do
    let pending = List.rev st.postponed in
    let solved = st.solved in
    st.postponed <- [];
    List.iter
      (fun (equation : postponed) ->
        if !failed = None then (
          let origin = st.origin in
          st.origin <- equation.origin;
          (try equate st equation.level equation.left equation.right
           with Mismatch -> failed := Some equation);
          st.origin <- origin))
      pending;
    progress :=
      st.solved <> solved || List.length st.postponed < List.length pending
  done;
  !failed

let level_leq st level left right =
  convertible st level (level_maximum st left right) right

let sort_leq st level left right =
  match (left, right) with
  | (VUniverse left | VProposition left), VUniverse right ->
      level_leq st level left right
  | VProposition left, VProposition right -> level_leq st level left right
  | VOmega left, VOmega right -> left <= right
  | (VUniverse _ | VProposition _), VOmega _ -> true
  | _ -> false

let strengthen_level st level value =
  (* The level does not mention the innermost variable; rebind it to a dummy. *)
  let term = quote st (level + 1) value in
  let rec environment count =
    if count < 0 then [] else VRigid (count, []) :: environment (count - 1)
  in
  eval st (zero_level :: environment (level - 1)) term

(* The sort of a function type whose codomain sort lives under the bound
   variable. A codomain level that depends on that variable has no finite
   level, so the function type lives in Setω. *)
let pi_sort st level domain codomain =
  let dependent value = free_in 0 (quote st (level + 1) value) in
  match (domain, codomain) with
  | VOmega left, VOmega right -> VOmega (max left right)
  | VOmega omega, _ | _, VOmega omega -> VOmega omega
  | (VUniverse left | VProposition left), VUniverse right ->
      if dependent right then VOmega 0
      else VUniverse (level_maximum st left (strengthen_level st level right))
  | (VUniverse left | VProposition left), VProposition right ->
      if dependent right then VOmega 0
      else
        VProposition (level_maximum st left (strengthen_level st level right))

let successor_sort st = function
  | VUniverse level | VProposition level -> VUniverse (level_successor st level)
  | VOmega level -> VOmega (level + 1)
