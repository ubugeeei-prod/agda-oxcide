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
let rec invert st spine = exclave_
  match spine with
  | [] -> Some (0, [])
  | EApp argument :: rest -> (
      match invert st rest with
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
          | _ -> None))
  | EProj _ :: _ -> None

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
    | Sort (Universe level | Proposition level) -> go depth found level
    | Sort (Omega _) -> found
  in
  go 0 [] term

(* Quote [value] from a context of [codomain] variables into the body of a
   solution with [domain] parameters. [Exit] reports an escaping variable. *)
let rec rename_with identity st meta domain codomain (map @ local) value =
  enter st;
  let term =
    match force st value with
    | VRigid (variable, spine) -> (
        match
          if identity then
            if variable >= 0 && variable < codomain then This variable else Null
          else position variable map
        with
        | This position when position = repeated -> raise Exit
        | This position ->
            rename_spine identity st meta domain codomain map
              (Var (domain - position - 1))
              spine
        | Null -> (
            (* Not an argument itself, but perhaps its projection is: the
               innermost elimination is the last of the spine. *)
            match List.rev spine with
            | EProj (field, _) :: outer when field < 4096 -> (
                match position (projected_key variable field) map with
                | This position ->
                    rename_spine identity st meta domain codomain map
                      (Var (domain - position - 1))
                      (List.rev outer)
                | Null -> raise Exit)
            | _ -> raise Exit))
    | VFlex (other, spine) -> (
        if other = meta then raise Mismatch;
        match
          if st.metas.(other).frozen then position (frozen_key other) map
          else Null
        with
        | This position -> Var (domain - position - 1)
        | Null ->
            rename_spine identity st meta domain codomain map (Meta other) spine
        )
    | VDef (id, spine) | VBlocked (id, spine, _) ->
        rename_spine identity st meta domain codomain map (Def id) spine
    | VCon (constructor, fields) ->
        rename_fields identity st meta domain codomain map constructor fields
    | VLam (binder, closure) ->
        Lam
          ( binder,
            rename_with identity st meta (domain + 1) (codomain + 1)
              (if identity then map
               else stack_ (stack_ (codomain, domain) :: map))
              (instantiate st closure (VRigid (codomain, []))) )
    | VPi (binder, type_, closure) ->
        Pi
          ( binder,
            rename_with identity st meta domain codomain map type_,
            rename_with identity st meta (domain + 1) (codomain + 1)
              (if identity then map
               else stack_ (stack_ (codomain, domain) :: map))
              (instantiate st closure (VRigid (codomain, []))) )
    | VSort (VUniverse level) ->
        Sort (Universe (rename_with identity st meta domain codomain map level))
    | VSort (VProposition level) ->
        Sort
          (Proposition (rename_with identity st meta domain codomain map level))
    | VSort (VOmega level) -> Sort (Omega level)
    | VLit literal -> Lit literal
    | VLevel (constant, atoms) ->
        level_term constant
          (rename_atoms identity st meta domain codomain map atoms)
  in
  st.depth <- st.depth - 1;
  term

and rename_spine identity st meta domain codomain (map @ local) head spine =
  match spine with
  | [] -> head
  | EApp argument :: rest ->
      let fn = rename_spine identity st meta domain codomain map head rest in
      App (fn, rename_with identity st meta domain codomain map argument)
  | EProj (field, projection) :: rest ->
      Proj
        ( rename_spine identity st meta domain codomain map head rest,
          field,
          projection )

and rename_fields identity st meta domain codomain (map @ local) constructor =
  function
  | [] -> Con constructor
  | field :: rest ->
      let head =
        rename_fields identity st meta domain codomain map constructor rest
      in
      App (head, rename_with identity st meta domain codomain map field)

and rename_atoms identity st meta domain codomain (map @ local) = function
  | [] -> []
  | (atom, offset) :: rest ->
      (rename_with identity st meta domain codomain map atom, offset)
      :: rename_atoms identity st meta domain codomain map rest

let rename st meta domain codomain (map @ local) value =
  rename_with false st meta domain codomain map value

let rename_full st meta level value =
  rename_with true st meta level level [] value
