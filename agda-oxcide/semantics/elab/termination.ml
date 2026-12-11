open Core
open Session

type order = Size_change.order = Unknown | Le | Lt

let is_opaque = function VDef (id, []) -> id = Core.erased | _ -> false

(* Matrix rows and columns may have different types. Compare their shapes
   without typed conversion rules such as record eta. *)
let same_shape core size left right =
  left == right
  ||
  match (left, right) with
  | VRigid (left, []), VRigid (right, []) -> left = right
  | VLit left, VLit right -> left = right
  | VRigid (a, _), VRigid (b, _)
  | VCon (a, _), VCon (b, _)
  | (VDef (a, _) | VBlocked (a, _, _)), (VDef (b, _) | VBlocked (b, _, _))
  | VFlex (a, _), VFlex (b, _) ->
      a = b
      && Core.equal_terms
           (Core.quote core size left)
           (Core.quote core size right)
  | _ -> false

(* How a call argument relates to a parameter pattern of the caller. *)
let rec compare_size core size argument pattern =
  let argument = Core.force core argument in
  let pattern = Core.force core pattern in
  if is_opaque argument || is_opaque pattern then Unknown
  else if same_shape core size argument pattern then Le
  else
    let applied () =
      match argument with
      | VRigid (variable, _ :: _) ->
          compare_size core size (VRigid (variable, [])) pattern
      | _ -> Unknown
    in
    match pattern with
    | VCon (constructor, fields) -> (
        let rec contained = function
          | [] -> Unknown
          | field :: rest -> (
              match compare_size core size argument field with
              | Unknown -> contained rest
              | Lt -> Lt
              | Le ->
                  let datatype =
                    (Core.constructor_info core constructor).datatype
                  in
                  if not (Core.eta_record core datatype) then Lt
                  else if
                    List.exists
                      (fun field -> compare_size core size argument field = Lt)
                      rest
                  then Lt
                  else Le)
        in
        (* Eta can introduce a record constructor around any neutral receiver.
           Dropping that wrapper preserves only the descent of the field. *)
        match contained fields with
        | (Lt | Le) as order -> order
        | Unknown -> (
            match argument with
            | VCon (other, others)
              when other = constructor
                   && List.length others = List.length fields ->
                let orders = List.map2 (compare_size core size) others fields in
                if List.mem Unknown orders then Unknown
                else if List.mem Lt orders then Lt
                else Le
            | _ -> applied ()))
    | VLit (Nat number) -> (
        (* The proper subterms of a compact numeral are its predecessors. *)
        match argument with
        | VLit (Nat smaller) when smaller < number -> Lt
        | _ -> Unknown)
    | _ -> applied ()

let rec tree_arity = function
  | Bind rest -> 1 + tree_arity rest
  | Bound (_, rest) -> tree_arity rest
  | Split_literal { cases; fallback; _ } ->
      Iarray.fold_left
        (fun arity (_, subtree) -> max arity (tree_arity subtree))
        (tree_arity fallback) cases
  | Split { branches; _ } ->
      Iarray.fold_left
        (fun arity branch ->
          match branch with
          | Some (_, subtree) -> max arity (tree_arity subtree)
          | None -> arity)
        0 branches
  | Body _ | Unreachable -> 0

let[@zero_alloc strict] rec group_member (id : int) (functions @ local) =
  match functions with
  | [] -> false
  | (other, _, _, _) :: rest -> other = id || group_member id rest

(* Only a group reference or a metavariable can expose a recursive call.
   Scan applications from the last argument to the head, so a long chain of
   applications stays in tail position. *)
let[@zero_alloc strict] rec may_call (functions @ local) (term @ local) =
  match term with
  | Def id -> group_member id functions
  | Meta _ -> true
  | App (fn, argument) -> may_call functions argument || may_call functions fn
  | Pi (_, domain, body) -> may_call functions domain || may_call functions body
  | Lam (_, body) | Proj (body, _, _) | Sort (Universe body | Proposition body)
    ->
      may_call functions body
  | Var _ | Con _ | Lit _ | Sort (Omega _) -> false

external make_slots : int -> value -> value array @ local @@ portable
  = "%makearray_dynamic"

let environment_slots size env = exclave_
  let slots = make_slots size (VDef (Core.erased, [])) in
  let rec fill (slots @ local) index = function
    | [] -> ()
    | value :: rest ->
        slots.(index) <- value;
        fill slots (index + 1) rest
  in
  fill slots 0 env;
  slots

let refresh_environment core size env =
  let slots = environment_slots size env in
  let[@tail_mod_cons] rec refresh (slots @ local) = function
    | [] -> []
    | value :: rest ->
        let value =
          match value with
          | VRigid (level, []) ->
              Core.tick core;
              slots.(size - 1 - level)
          | _ -> Core.eval core env (Core.quote core size value)
        in
        value :: refresh slots rest
  in
  refresh slots env [@nontail]

(* Check a group of mutually recursive functions. Each recursive call found in
   a case-tree leaf is compared with the caller's parameter patterns; the call
   graph is then closed and inspected by the size-change library. *)
let check e group =
  let core = e.core in
  let functions =
    List.filter_map
      (fun (id, token) ->
        match (Core.global core id).definition with
        | Function ({ tree = Some tree; _ } as fn) -> Some (id, token, fn, tree)
        | _ -> None)
      group
  in
  (* Scan before reconstructing branch environments. Metavariables still
     need the regular walk to examine their instantiated terms. *)
  let rec has_calls tree =
    Core.tick core;
    match tree with
    | Bind rest -> has_calls rest
    | Bound (term, rest) -> may_call functions term || has_calls rest
    | Split { branches; _ } ->
        Iarray.exists
          (function Some (_, subtree) -> has_calls subtree | None -> false)
          branches
    | Split_literal { cases; fallback; _ } ->
        Iarray.exists (fun (_, subtree) -> has_calls subtree) cases
        || has_calls fallback
    | Body term -> may_call functions term
    | Unreachable -> false
  in
  let arity id =
    match List.find_opt (fun (other, _, _, _) -> other = id) functions with
    | Some (_, _, _, tree) -> tree_arity tree
    | None -> 0
  in
  (* Calls are compared without unfolding the functions being checked. *)
  List.iter (fun (_, _, (fn : function_), _) -> fn.tree <- None) functions;
  let restore () =
    List.iter
      (fun (_, _, (fn : function_), tree) -> fn.tree <- Some tree)
      functions
  in
  let graph = Size_change.create () in
  let record caller parameters size callee arguments =
    let arguments = Array.of_list arguments in
    let parameters = Array.of_list parameters in
    let rows = arity callee and columns = Array.length parameters in
    let relation row column =
      if row >= Array.length arguments then Unknown
      else compare_size core size arguments.(row) parameters.(column)
    in
    let matrix =
      if Size_change.uses_dense_rows ~rows ~columns then
        Size_change.matrix ~rows ~columns relation
      else
        (* Only an argument with the same rigid head can relate to a bare
           parameter. Every other parameter keeps the complete comparison. *)
        let variables = Hashtbl.create columns in
        let other = ref [] in
        for column = columns - 1 downto 0 do
          match Core.force core parameters.(column) with
          | VRigid (level, []) ->
              let previous =
                Option.value ~default:[] (Hashtbl.find_opt variables level)
              in
              Hashtbl.replace variables level (column :: previous)
          | _ -> other := column :: !other
        done;
        Size_change.matrix_rows ~rows ~columns (fun row emit ->
            if row < Array.length arguments then
              let related =
                match Core.force core arguments.(row) with
                | VRigid (level, _) ->
                    Option.value ~default:[] (Hashtbl.find_opt variables level)
                | _ -> []
              in
              let rec merge left right =
                match (left, right) with
                | col :: next, [] ->
                    emit col Le;
                    merge next []
                | col :: next, head :: _ when col < head ->
                    emit col Le;
                    merge next right
                | _, col :: next ->
                    let order = relation row col in
                    if order <> Unknown then emit col order;
                    merge left next
                | [], [] -> ()
              in
              merge related !other [@nontail])
    in
    Size_change.add graph ~caller ~callee matrix
  in
  let rec identity size =
    if size = 0 then [] else VRigid (size - 1, []) :: identity (size - 1)
  in
  let rec meta_free = function
    | Meta _ -> false
    | App (fn, argument) -> meta_free fn && meta_free argument
    | Lam (_, body) -> meta_free body
    | Pi (_, domain, body) -> meta_free domain && meta_free body
    | Proj (record, _, _) -> meta_free record
    | Sort (Universe level | Proposition level) -> meta_free level
    | Var _ | Def _ | Con _ | Lit _ | Sort (Omega _) -> true
  in
  (* Keep variables, constructors, solved metas, and canonical projections.
     The opaque fallback prevents an ordinary function call such as
     [pred (suc n)] from contributing evidence about [n]. *)
  let opaque = Core.eval core [] (Def Core.erased) in
  let canonical_projection id =
    match Hashtbl.find_opt e.session.fields id with
    | Some (record, field) -> (
        match datatype_of e record with
        | Some
            {
              record = true;
              defined = true;
              parameters;
              projections;
              irrelevant;
              _;
            }
          when field >= 0
               && field < Array.length projections
               && field < Array.length irrelevant
               && projections.(field) = id
               && not irrelevant.(field) ->
            Some (parameters, field)
        | _ -> None)
    | None -> None
  in
  let rec receiver parameters arguments =
    match (parameters, arguments) with
    | 0, [ record ] -> Some record
    | parameters, _ :: rest when parameters > 0 ->
        Core.tick core;
        receiver (parameters - 1) rest
    | _ -> None
  in
  let rec shape env term =
    match term with
    | Var index -> List.nth env index
    | Con _ | Lit _ | Meta _ -> Core.eval core env term
    | App _ -> (
        let head, arguments = Core.spine_view [] term in
        match head with
        | Var _ | Con _ ->
            List.fold_left
              (fun fn argument -> Core.apply core fn (shape env argument))
              (shape env head) arguments
        | Meta _ -> Core.eval core env term
        | Def id -> (
            match canonical_projection id with
            | Some (parameters, field) -> (
                match receiver parameters arguments with
                | Some record -> projected env record field id ~canonical:true
                | None -> opaque)
            | None -> opaque)
        | _ -> opaque)
    | Proj (record, field, projection) ->
        projected env record field projection ~canonical:false
    | Def _ | Lam _ | Pi _ | Sort _ -> opaque
  and projected env record field projection ~canonical =
    match Core.force core (shape env record) with
    | VCon _ as value -> Core.project core value field projection
    | VRigid (_, []) as value
      when canonical
           ||
           match canonical_projection projection with
           | Some (_, index) -> index = field
           | None -> false ->
        (* Retain the elimination, so a projection is at most its receiver
           in a call matrix and cannot refine the receiver's slot as an alias. *)
        Core.project core value field projection
    | _ -> opaque
  in
  (* [parameters] are the caller's parameter patterns as values. *)
  let rec calls caller parameters env size term =
    match term with
    | App _ | Def _ | Meta _ -> (
        let head, arguments = Core.spine_view [] term in
        match head with
        | Def callee when group_member callee functions ->
            record caller (Lazy.force parameters) size callee
              (List.map (shape env) arguments);
            List.iter (calls caller parameters env size) arguments
        | Meta _ ->
            (* A solved metavariable may hide calls: inspect its value,
                   which is a term over the variables in scope. *)
            let expanded = Core.quote core size (Core.eval core env term) in
            if meta_free expanded then
              calls caller parameters (identity size) size expanded
        | Def _ -> List.iter (calls caller parameters env size) arguments
        | _ ->
            calls caller parameters env size head;
            List.iter (calls caller parameters env size) arguments)
    | Lam (_, body) ->
        calls caller parameters (VRigid (size, []) :: env) (size + 1) body
    | Pi (_, domain, body) ->
        calls caller parameters env size domain;
        calls caller parameters (VRigid (size, []) :: env) (size + 1) body
    | Proj (record, _, _) -> calls caller parameters env size record
    | Sort (Universe level | Proposition level) ->
        calls caller parameters env size level
    | Var _ | Con _ | Lit _ | Sort (Omega _) -> ()
  in
  (* Compare the original branch's parameters when a recursive call is found.
     Analysis beneath a lambda may already have extended its own context. *)
  let patterns env size = function
    | [] -> lazy []
    | parameters when size < 64 ->
        Lazy.from_val
          (List.rev_map
             (fun level -> List.nth env (size - 1 - level))
             parameters)
    | parameters ->
        lazy
          (let slots = environment_slots size env in
           let rec collect (slots @ local) found = function
             | [] -> found
             | level :: rest ->
                 collect slots (slots.(size - 1 - level) :: found) rest
           in
           collect slots [] parameters [@nontail])
  in
  let rec walk caller tree env size parameters =
    match tree with
    | Bind rest ->
        walk caller rest
          (VRigid (size, []) :: env)
          (size + 1) (size :: parameters)
    | Bound (term, rest) ->
        calls caller (patterns env size parameters) env size term;
        walk caller rest (shape env term :: env) (size + 1) parameters
    | Unreachable -> ()
    | Body term -> calls caller (patterns env size parameters) env size term
    | Split_literal { cases; fallback; _ } ->
        (* Strings and characters have no constructor fields to descend into. *)
        Iarray.iter
          (fun (_, subtree) ->
            Core.tick core;
            walk caller subtree env size parameters)
          cases;
        walk caller fallback env size parameters
    | Split { slot; data; branches; index_refinements } ->
        let info = Option.get (datatype_of e data) in
        let descend ordinal subtree ~refresh env size =
          let refinements =
            match index_refinements with
            | None -> []
            | Some branches -> Iarray.get branches ordinal
          in
          let rec update index values = function
            | [] -> values
            | (next, term) :: remaining as refinements -> (
                match values with
                | value :: tail ->
                    if index = next then
                      shape env term :: update (index + 1) tail remaining
                    else value :: update (index + 1) tail refinements
                | [] -> raise (Internal "termination index refinement"))
          in
          let env = update 0 env refinements in
          let env =
            if refresh || refinements <> [] then
              refresh_environment core size env
            else env
          in
          walk caller subtree env size parameters
        in
        Iarray.iteri
          (fun ordinal branch ->
            match branch with
            | None -> ()
            | Some (count, subtree) -> (
                let constructor = info.constructors.(ordinal) in
                match Core.force core (List.nth env (size - 1 - slot)) with
                | VRigid (variable, []) ->
                    let fields =
                      List.init count (fun index -> VRigid (size + index, []))
                    in
                    let value =
                      List.fold_left (Core.apply core)
                        (Core.eval core [] (Con constructor))
                        fields
                    in
                    let extended = List.rev_append fields env in
                    let total = size + count in
                    let index = total - 1 - variable in
                    let substituted =
                      List.mapi
                        (fun position current ->
                          if position = index then value else current)
                        extended
                    in
                    descend ordinal subtree ~refresh:true substituted total
                | VCon (found, fields) when found = constructor ->
                    descend ordinal subtree ~refresh:false (fields @ env)
                      (size + count)
                | VLit (Nat number) -> (
                    match (builtin e "ZERO", builtin e "SUC") with
                    | Some zero, _ when constructor = zero && number = 0 ->
                        descend ordinal subtree ~refresh:false env size
                    | _, Some suc when constructor = suc && number > 0 ->
                        descend ordinal subtree ~refresh:false
                          (VLit (Nat (number - 1)) :: env)
                          (size + 1)
                    | _ -> ())
                | _ ->
                    (* An eta-record split on a neutral value projects. *)
                    let scrutinee = List.nth env (size - 1 - slot) in
                    let fields = ref [] in
                    Array.iteri
                      (fun field projection ->
                        fields :=
                          Core.project core scrutinee field projection
                          :: !fields)
                      info.projections;
                    if List.length !fields = count then
                      descend ordinal subtree ~refresh:false (!fields @ env)
                        (size + count)))
          branches
  in
  (try
     List.iter
       (fun (id, _, _, tree) -> if has_calls tree then walk id tree [] 0 [])
       functions
   with error ->
     restore ();
     raise
       (match error with
       | Size_change.Resource_exhausted -> Resource_exhausted Steps
       | error -> error));
  restore ();
  let closed =
    try Size_change.check graph
    with Size_change.Resource_exhausted -> raise (Resource_exhausted Steps)
  in
  match closed with
  | None -> ()
  | Some caller ->
      let token =
        match List.find_opt (fun (id, _, _, _) -> id = caller) functions with
        | Some (_, token, _, _) -> token
        | None -> 0
      in
      fail e token
        (Printf.sprintf
           "termination checking failed for %s: a recursive call does not \
            decrease any argument"
           (Core.short_name (Core.global core caller).name))
