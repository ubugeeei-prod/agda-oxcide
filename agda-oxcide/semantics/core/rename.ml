open Term
open Eval

(* Renamings map variables to positions; compare their keys as integers. *)
let rec position key = function
  | [] -> None
  | (other, found) :: rest ->
      if Int.equal other key then Some found else position key rest

let mapped key map = List.exists (fun (other, _) -> Int.equal other key) map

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
let rec full_context size = function
  | [] -> size = 0
  | EApp (VRigid (variable, [])) :: rest when size > 0 && variable = size - 1 ->
      full_context (size - 1) rest
  | _ -> false

(* The positions of the arguments of a metavariable, when they make a
   pattern: how many there are, and the key of each with its position. *)
let rec invert st spine =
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
let rec rename_with identity st meta domain codomain map value =
  enter st;
  let term =
    match force st value with
    | VRigid (variable, spine) -> (
        match
          if identity then
            if variable >= 0 && variable < codomain then Some variable else None
          else position variable map
        with
        | Some position when position = repeated -> raise Exit
        | Some position ->
            rename_spine identity st meta domain codomain map
              (Var (domain - position - 1))
              spine
        | None -> (
            (* Not an argument itself, but perhaps its projection is: the
               innermost elimination is the last of the spine. *)
            match List.rev spine with
            | EProj (field, _) :: outer when field < 4096 -> (
                match position (projected_key variable field) map with
                | Some position ->
                    rename_spine identity st meta domain codomain map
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
        | None ->
            rename_spine identity st meta domain codomain map (Meta other) spine
        )
    | VDef (id, spine) | VBlocked (id, spine, _) ->
        rename_spine identity st meta domain codomain map (Def id) spine
    | VCon (constructor, fields) ->
        List.fold_right
          (fun field head ->
            App (head, rename_with identity st meta domain codomain map field))
          fields (Con constructor)
    | VLam (binder, closure) ->
        Lam
          ( binder,
            rename_with identity st meta (domain + 1) (codomain + 1)
              (if identity then map else (codomain, domain) :: map)
              (instantiate st closure (VRigid (codomain, []))) )
    | VPi (binder, type_, closure) ->
        Pi
          ( binder,
            rename_with identity st meta domain codomain map type_,
            rename_with identity st meta (domain + 1) (codomain + 1)
              (if identity then map else (codomain, domain) :: map)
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
          (List.map
             (fun (atom, offset) ->
               (rename_with identity st meta domain codomain map atom, offset))
             atoms)
  in
  st.depth <- st.depth - 1;
  term

and rename_spine identity st meta domain codomain map head spine =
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

let rename st meta domain codomain map value =
  rename_with false st meta domain codomain map value

let rename_full st meta level value =
  rename_with true st meta level level [] value
