open Term
open Eval

(* Renamings map variables to positions; compare their keys as integers. *)
let[@zero_alloc strict] rec position key (map : (int * int) list @ local) =
  match map with
  | [] -> Null
  | (other, found) :: rest ->
      if Int.equal other key then This found else position key rest

let[@zero_alloc strict] mapped key (map @ local) =
  match position key map with Null -> false | This _ -> true

let[@zero_alloc strict] rec projected variable (map : (int * int) list @ local)
    =
  match map with
  | [] -> false
  | (key, _) :: rest ->
      (key < 0 && (-key - 1) / 4096 = variable) || projected variable rest

(* The arguments of a pattern are distinct variables. A projection of a
   variable counts as a variable of its own, [fst p] and [snd p] being as
   good as two variables, provided [p] itself is not also an argument. Such a
   pair is kept in the map under a negative key. *)
let projected_key variable field = -(1 + field + (4096 * variable))
let repeated = -1

(* The key under which a frozen metavariable that is an argument is kept:
   below every key of a variable or of a projection. *)
let frozen_key meta = min_int + meta

(* Fresh metavariables usually receive the entire context, newest first. That
   substitution is the identity: neither a position list nor a search is needed.
   Recognize only raw variables; every other spine keeps the general path. *)
let[@zero_alloc strict] rec full_context size = function
  | [] -> size = 0
  | EApp (VRigid (variable, [])) :: rest when size > 0 && variable = size - 1 ->
      full_context (size - 1) rest
  | _ -> false

(* The positions of the arguments of a metavariable, when they make a
   pattern: how many there are, and the key of each with its position. *)
let rec invert_spine st spine = exclave_
  match spine with
  | [] -> Some (0, [])
  | EApp argument :: rest -> (
      match invert_spine st rest with
      | None -> None
      | Some (domain, map) -> (
          match force st argument with
          | VRigid (variable, [])
            when (not (mapped variable map)) && not (projected variable map) ->
              Some (domain + 1, (variable, domain) :: map)
          | VFlex (frozen, _)
            when st.metas.(frozen).frozen
                 && not (mapped (frozen_key frozen) map) ->
              (* A frozen metavariable is a fixed unknown: as an argument it
                 is as good as a variable. *)
              Some (domain + 1, (frozen_key frozen, domain) :: map)
          | VRigid (variable, []) when not (projected variable map) ->
              (* The same variable again. Which of its positions a solution
                 would mean cannot be told, so it may not mention the
                 variable at all; then the positions do not matter. *)
              Some (domain + 1, (variable, repeated) :: map)
          | VRigid (variable, [ EProj (field, _) ])
            when field < 4096
                 && (not (mapped variable map))
                 && not (mapped (projected_key variable field) map) ->
              Some (domain + 1, (projected_key variable field, domain) :: map)
          | VDef (head, _) when head = erased ->
              (* An irrelevant argument cannot be matched on and any value
                 can stand for it, so it is not inverted: the solution
                 ignores it. Upstream also keeps an irrelevant variable for
                 irrelevant uses in the solution; agx does not, so such a
                 solution escapes the scope and stays unsolved. *)
              Some (domain + 1, map)
          | _ -> None))
  | EProj _ :: _ -> None

let invert st spine = exclave_ invert_spine st spine
let absent = -2
let min_dense_width = 32
let max_dense_width = 4096

(* A dense table is worthwhile only when both the argument count and the
   addressable context justify it. Inspect raw values without forcing them:
   anything that needs reduction or uses a projected key takes the slow path. *)
let[@zero_alloc strict] rec dense_width level width = function
  | [] -> if width >= min_dense_width && level <= 4 * width then width else 0
  | EApp (VRigid (variable, [])) :: rest
    when width < max_dense_width && variable >= 0 && variable < level ->
      dense_width level (width + 1) rest
  | _ -> 0

external make_positions : int -> int -> int array @ local @@ portable
  = "%makearray_dynamic"

let[@zero_alloc] rec fill_positions (positions : int array @ local) slot =
  function
  | [] -> ()
  | EApp (VRigid (variable, [])) :: rest ->
      positions.(variable) <-
        (if positions.(variable) = absent then slot else repeated);
      fill_positions positions (slot - 1) rest
  | _ -> raise (Internal "non-variable argument in a dense inverse")

type inverse = Identity | Sparse of (int * int) list | Dense of int array

let[@zero_alloc strict] rigid_position domain codomain (inverse @ local)
    variable =
  match inverse with
  | Identity ->
      if variable >= 0 && variable < codomain then This variable else Null
  | Sparse map -> position variable map
  | Dense positions ->
      let level = Array.length positions in
      if variable < 0 || variable >= codomain then Null
      else if variable >= level then This (domain - (codomain - variable))
      else
        let slot = positions.(variable) in
        if slot = absent then Null else This slot

let extend domain codomain (inverse @ local) @ local =
  match inverse with
  | Sparse map -> exclave_ Sparse ((codomain, domain) :: map)
  | Identity | Dense _ -> inverse

(* The variables of a context of [level] slots that a term mentions. *)
let free_variables level term =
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
    | Sort (Universe level | Proposition level | Strict level) ->
        go depth found level
    | Sort
        ( Omega _ | Strict_omega _ | Proposition_omega _ | Interval_universe
        | Level_universe | Size_universe ) ->
        found
  in
  go 0 [] term

(* Quote [value] from a context of [codomain] variables into the body of a
   solution with [domain] parameters. [Exit] reports an escaping variable. *)
let rec rename_with st meta domain codomain (inverse @ local) value =
  enter st;
  let term =
    match force st value with
    | VRigid (variable, spine) -> (
        match rigid_position domain codomain inverse variable with
        | This position when position = repeated -> raise Exit
        | This position ->
            rename_spine st meta domain codomain inverse
              (Var (domain - position - 1))
              spine
        | Null -> (
            (* Not an argument itself, but perhaps its projection is: the
               innermost elimination is the last of the spine. *)
            match inverse with
            | Identity | Dense _ -> raise Exit
            | Sparse map -> (
                match List.rev spine with
                | EProj (field, _) :: outer when field < 4096 -> (
                    match position (projected_key variable field) map with
                    | This position ->
                        rename_spine st meta domain codomain inverse
                          (Var (domain - position - 1))
                          (List.rev outer)
                    | Null -> raise Exit)
                | _ -> raise Exit)))
    | VFlex (other, spine) -> (
        if other = meta then raise Mismatch;
        match
          match inverse with
          | Sparse map when st.metas.(other).frozen ->
              position (frozen_key other) map
          | _ -> Null
        with
        | This position -> Var (domain - position - 1)
        | Null ->
            rename_spine st meta domain codomain inverse (Meta other) spine)
    | VDef (id, spine) | VBlocked (id, spine, _) ->
        rename_spine st meta domain codomain inverse (Def id) spine
    | VCon (constructor, fields) ->
        rename_fields st meta domain codomain inverse constructor fields
    | VLam (binder, closure) ->
        Lam
          ( binder,
            rename_with st meta (domain + 1) (codomain + 1)
              (extend domain codomain inverse)
              (instantiate st closure (VRigid (codomain, []))) )
    | VPi (binder, type_, closure) ->
        Pi
          ( binder,
            rename_with st meta domain codomain inverse type_,
            rename_with st meta (domain + 1) (codomain + 1)
              (extend domain codomain inverse)
              (instantiate st closure (VRigid (codomain, []))) )
    | VSort (VUniverse level) ->
        Sort (Universe (rename_with st meta domain codomain inverse level))
    | VSort (VProposition level) ->
        Sort (Proposition (rename_with st meta domain codomain inverse level))
    | VSort (VOmega level) -> Sort (Omega level)
    | VSort (VStrict level) ->
        Sort (Strict (rename_with st meta domain codomain inverse level))
    | VSort (VStrict_omega level) -> Sort (Strict_omega level)
    | VSort (VProposition_omega level) -> Sort (Proposition_omega level)
    | VSort VInterval_universe -> Sort Interval_universe
    | VSort VLevel_universe -> Sort Level_universe
    | VSort VSize_universe -> Sort Size_universe
    | VLit literal -> Lit literal
    | VLevel (constant, atoms) ->
        level_term constant (rename_atoms st meta domain codomain inverse atoms)
  in
  st.depth <- st.depth - 1;
  term

and rename_spine st meta domain codomain (inverse @ local) head spine =
  match spine with
  | [] -> head
  | EApp argument :: rest ->
      let fn = rename_spine st meta domain codomain inverse head rest in
      App (fn, rename_with st meta domain codomain inverse argument)
  | EProj (field, projection) :: rest ->
      Proj
        ( rename_spine st meta domain codomain inverse head rest,
          field,
          projection )

and rename_fields st meta domain codomain (inverse @ local) constructor =
  function
  | [] -> Con constructor
  | field :: rest ->
      let head =
        rename_fields st meta domain codomain inverse constructor rest
      in
      App (head, rename_with st meta domain codomain inverse field)

and rename_atoms st meta domain codomain (inverse @ local) = function
  | [] -> []
  | (atom, offset) :: rest ->
      (rename_with st meta domain codomain inverse atom, offset)
      :: rename_atoms st meta domain codomain inverse rest

let rename st meta domain codomain (map @ local) value =
  rename_with st meta domain codomain (stack_ Sparse map) value [@nontail]

let rename_full st meta level value =
  rename_with st meta level level Identity value

type solution = { arity : int; body : term @@ global }

let rename_pattern st meta level spine value @ local =
  let width =
    if level < min_dense_width || level > max_dense_width then 0
    else dense_width level 0 spine
  in
  if width <> 0 then (
    let positions = make_positions level absent in
    fill_positions positions (width - 1) spine;
    let body = rename_with st meta width level (stack_ Dense positions) value in
    exclave_ Some { arity = width; body })
  else
    match invert st spine with
    | None -> None
    | Some (arity, map) ->
        let body = rename st meta arity level map value in
        exclave_ Some { arity; body }
