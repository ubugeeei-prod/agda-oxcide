type visibility = Explicit | Implicit | Instance
type binder = { name : string; visibility : visibility; irrelevant : bool }
type literal = Nat of int | Text of string | Character of int

type term =
  | Var of int
  | Def of int
  | Con of int
  | Meta of int
  | Lam of binder * term
  | Pi of binder * term * term
  | App of term * term
  | Proj of term * int * int
  | Sort of sort
  | Lit of literal

and sort = Universe of term | Proposition of term | Omega of int

type value =
  | VRigid of int * spine
  | VFlex of int * spine
  | VDef of int * spine
  | VBlocked of int * spine * int
  | VCon of int * value list
  | VLam of binder * closure
  | VPi of binder * value * closure
  | VSort of vsort
  | VLit of literal
  | VLevel of int * (value * int) list

and vsort = VUniverse of value | VProposition of value | VOmega of int
and spine = elim list
and elim = EApp of value | EProj of int * int
and closure = { env : value list; body : term }

type tree =
  | Body of term
  | Bind of tree
  | Bound of term * tree
  | Split of { slot : int; data : int; branches : (int * tree) option array }
  | Unreachable

type builtin =
  | Nat_plus
  | Nat_minus
  | Nat_times
  | Nat_equal
  | Nat_less
  | Nat_div_helper
  | Nat_mod_helper

type primitive = Level_type | Level_zero | Level_suc | Level_max

type function_ = {
  mutable tree : tree option;
  mutable constant : value option;
  mutable builtin : builtin option;
}

type datatype = {
  parameters : int;
  indices : int;
  mutable constructors : int array;
  mutable record : bool;
  mutable eta : bool;
  mutable projections : int array;
  mutable positive : bool array;
  mutable defined : bool;
}

type constructor = {
  datatype : int;
  ordinal : int;
  parameters : int;
  fields : int;
}

type definition =
  | Axiom
  | Function of function_
  | Datatype of datatype
  | Constructor of constructor
  | Primitive of primitive

type global = {
  name : string;
  mutable type_ : term;
  mutable type_value : value;
  mutable definition : definition;
}

type meta = { mutable solution : value option; origin : int }
type postponed = { level : int; left : value; right : value; origin : int }
type resource = Steps | Depth | Globals | Metas | Literal

exception Mismatch
exception Resource_exhausted of resource
exception Internal of string

type t = {
  mutable globals : global array;
  mutable global_count : int;
  max_globals : int;
  mutable metas : meta array;
  mutable meta_count : int;
  max_metas : int;
  mutable postponed : postponed list;
  mutable solved : int;
  mutable fuel : int;
  mutable depth : int;
  max_depth : int;
  mutable origin : int;
  mutable nat_zero : int;
  mutable nat_suc : int;
  mutable bool_true : int;
  mutable bool_false : int;
}

let level_type = 0
let level_zero = 1
let level_suc = 2
let level_max = 3
let erased = 4
let rigid = -1
let undefined = -2
let unknown_level = 1 lsl 40

let dummy_global =
  { name = ""; type_ = Var 0; type_value = VLit (Nat 0); definition = Axiom }

let dummy_meta = { solution = None; origin = 0 }
let zero_level = VLevel (0, [])
let explicit name = { name; visibility = Explicit; irrelevant = false }

let add_global st ~name ~type_ ~type_value definition =
  if st.global_count = st.max_globals then raise (Resource_exhausted Globals);
  if st.global_count = Array.length st.globals then (
    let capacity = max 64 (2 * Array.length st.globals) in
    let globals = Array.make (min capacity st.max_globals) dummy_global in
    Array.blit st.globals 0 globals 0 st.global_count;
    st.globals <- globals);
  let id = st.global_count in
  st.globals.(id) <- { name; type_; type_value; definition };
  st.global_count <- id + 1;
  id

let create ?(max_steps = 100_000_000) ?(max_depth = 20_000)
    ?(max_globals = 4_000_000) ?(max_metas = 16_000_000) () =
  if max_steps < 0 || max_depth < 0 || max_globals < 5 || max_metas < 0 then
    invalid_arg "Core.create: invalid resource limit";
  let st =
    {
      globals = [||];
      global_count = 0;
      max_globals;
      metas = [||];
      meta_count = 0;
      max_metas;
      postponed = [];
      solved = 0;
      fuel = max_steps;
      depth = 0;
      max_depth;
      origin = 0;
      nat_zero = -1;
      nat_suc = -1;
      bool_true = -1;
      bool_false = -1;
    }
  in
  let level = Def level_type in
  let set = Sort (Universe (Def level_zero)) in
  let arrow domain codomain = Pi (explicit "_", domain, codomain) in
  let level_value = VDef (level_type, []) in
  let closure body = { env = []; body } in
  let add name type_ type_value primitive =
    ignore (add_global st ~name ~type_ ~type_value (Primitive primitive))
  in
  add "Level" set (VSort (VUniverse zero_level)) Level_type;
  add "lzero" level level_value Level_zero;
  add "lsuc" (arrow level level)
    (VPi (explicit "_", level_value, closure level))
    Level_suc;
  add "_⊔_"
    (arrow level (arrow level level))
    (VPi (explicit "_", level_value, closure (arrow level level)))
    Level_max;
  (* The canonical stand-in for every irrelevant argument. It is never
     inspected, so its recorded type is unused. *)
  ignore
    (add_global st ~name:"_" ~type_:set
       ~type_value:(VSort (VUniverse zero_level)) Axiom);
  st

let bind_naturals st ~zero ~suc =
  st.nat_zero <- zero;
  st.nat_suc <- suc

let bind_boolean st ~value id =
  if value then st.bool_true <- id else st.bool_false <- id

let global st id =
  if id < 0 || id >= st.global_count then raise (Internal "unknown global");
  st.globals.(id)

let global_count st = st.global_count
let remaining_steps st = st.fuel
let depth st = st.depth
let restore_depth st depth = st.depth <- depth

let tick st =
  if st.fuel = 0 then raise (Resource_exhausted Steps);
  st.fuel <- st.fuel - 1

let enter st =
  if st.depth >= st.max_depth then raise (Resource_exhausted Depth);
  st.depth <- st.depth + 1

let fresh_meta st =
  if st.meta_count = st.max_metas then raise (Resource_exhausted Metas);
  if st.meta_count = Array.length st.metas then (
    let capacity = max 64 (2 * Array.length st.metas) in
    let metas = Array.make (min capacity st.max_metas) dummy_meta in
    Array.blit st.metas 0 metas 0 st.meta_count;
    st.metas <- metas);
  let id = st.meta_count in
  st.metas.(id) <- { solution = None; origin = st.origin };
  st.meta_count <- id + 1;
  id

let meta_count st = st.meta_count
let meta_origin st id = st.metas.(id).origin
let meta_solved st id = st.metas.(id).solution <> None
let set_origin st origin = st.origin <- origin
let origin st = st.origin
let postponed st = st.postponed
let solved_count st = st.solved

let rec lookup env index =
  match env with
  | value :: rest -> if index = 0 then value else lookup rest (index - 1)
  | [] -> raise (Internal "unbound variable")

let spine_of arguments = List.rev_map (fun value -> EApp value) arguments

let constructor_info st id =
  match st.globals.(id).definition with
  | Constructor info -> info
  | _ -> raise (Internal "expected a constructor")

let datatype_info st id =
  match st.globals.(id).definition with
  | Datatype info -> info
  | _ -> raise (Internal "expected a datatype")

let eta_record st data =
  match st.globals.(data).definition with
  | Datatype { record = true; eta = true; _ } -> true
  | _ -> false

let checked_add left right =
  if left > max_int - right then raise (Resource_exhausted Literal);
  left + right

let checked_mul left right =
  if left <> 0 && right > max_int / left then raise (Resource_exhausted Literal);
  left * right

let rec field_at fields index =
  (* Constructor fields are stored newest first. *)
  match fields with
  | value :: rest -> if index = 0 then value else field_at rest (index - 1)
  | [] -> raise (Internal "missing constructor field")

let rec eval st env term =
  match term with
  | Var index -> lookup env index
  | Def id -> global_value st id
  | Con id -> if id = st.nat_zero then VLit (Nat 0) else VCon (id, [])
  | Meta id -> (
      match st.metas.(id).solution with
      | Some value -> value
      | None -> VFlex (id, []))
  | Lam (binder, body) -> VLam (binder, { env; body })
  | Pi (binder, domain, body) -> VPi (binder, eval st env domain, { env; body })
  | App (fn, argument) -> (
      match fn with
      | App _ | Def _ -> eval_application st env fn [ eval st env argument ]
      | _ -> apply st (eval st env fn) (eval st env argument))
  | Proj (record, field, projection) ->
      project st (eval st env record) field projection
  | Sort sort -> VSort (eval_sort st env sort)
  | Lit literal -> VLit literal

and eval_sort st env = function
  | Universe level -> VUniverse (eval st env level)
  | Proposition level -> VProposition (eval st env level)
  | Omega level -> VOmega level

and eval_application st env head arguments =
  match head with
  | App (fn, argument) ->
      eval_application st env fn (eval st env argument :: arguments)
  | Def id -> apply_global st id arguments
  | _ -> List.fold_left (apply st) (eval st env head) arguments

and global_value st id =
  match st.globals.(id).definition with
  | Function { constant = Some value; _ } -> value
  | Function _ -> apply_global st id []
  | Primitive Level_zero -> zero_level
  | _ -> VDef (id, [])

and apply_global st id arguments =
  match st.globals.(id).definition with
  | Function fn -> (
      match fn.tree with
      | None -> VBlocked (id, spine_of arguments, undefined)
      | Some tree -> (
          let fast =
            match fn.builtin with
            | Some builtin -> builtin_nat st builtin arguments
            | None -> None
          in
          match fast with
          | Some value -> value
          | None ->
              enter st;
              let value = run st id tree [] 0 arguments arguments in
              st.depth <- st.depth - 1;
              value))
  | Primitive primitive -> (
      match (primitive, arguments) with
      | Level_suc, [ level ] -> level_successor st level
      | Level_max, [ left; right ] -> level_maximum st left right
      | Level_zero, [] -> zero_level
      | _ -> VDef (id, spine_of arguments))
  | Axiom | Datatype _ -> VDef (id, spine_of arguments)
  | Constructor _ -> raise (Internal "constructor used as a definition")

and builtin_nat st builtin arguments =
  let boolean value =
    if st.bool_true < 0 || st.bool_false < 0 then None
    else Some (VCon ((if value then st.bool_true else st.bool_false), []))
  in
  match (builtin, arguments) with
  | (Nat_plus | Nat_minus | Nat_times | Nat_equal | Nat_less), [ left; right ]
    -> (
      match (force st left, force st right) with
      | VLit (Nat left), VLit (Nat right) -> (
          match builtin with
          | Nat_plus -> Some (VLit (Nat (checked_add left right)))
          | Nat_minus -> Some (VLit (Nat (max 0 (left - right))))
          | Nat_times -> Some (VLit (Nat (checked_mul left right)))
          | Nat_equal -> boolean (left = right)
          | Nat_less -> boolean (left < right)
          | Nat_div_helper | Nat_mod_helper -> None)
      | _ -> None)
  | (Nat_div_helper | Nat_mod_helper), [ k; m; n; j ] -> (
      match (force st k, force st m, force st n, force st j) with
      | VLit (Nat k), VLit (Nat m), VLit (Nat n), VLit (Nat j) ->
          let divisor = checked_add m 1 in
          if builtin = Nat_div_helper then
            if n > j then
              Some
                (VLit
                   (Nat
                      (checked_add k
                         (checked_add (n - j - 1) divisor / divisor))))
            else Some (VLit (Nat k))
          else if n > j then Some (VLit (Nat ((n - j - 1) mod divisor)))
          else Some (VLit (Nat (checked_add k n)))
      | _ -> None)
  | _ -> None

and run st id tree env size arguments all =
  match tree with
  | Body body ->
      tick st;
      let value = eval st env body in
      List.fold_left (apply st) value arguments
  | Bind rest -> (
      match arguments with
      | argument :: remaining ->
          run st id rest (argument :: env) (size + 1) remaining all
      | [] -> VDef (id, spine_of all))
  | Bound (term, rest) ->
      run st id rest (eval st env term :: env) (size + 1) arguments all
  | Unreachable -> VBlocked (id, spine_of all, rigid)
  | Split { slot; data; branches } -> (
      let scrutinee = force st (lookup env (size - 1 - slot)) in
      let branch ordinal fields =
        match branches.(ordinal) with
        | Some (count, subtree) ->
            run st id subtree (fields @ env) (size + count) arguments all
        | None -> VBlocked (id, spine_of all, rigid)
      in
      match scrutinee with
      | VCon (constructor, fields) ->
          branch (constructor_info st constructor).ordinal fields
      | VLit (Nat number) when st.nat_zero >= 0 ->
          if number = 0 then branch (constructor_info st st.nat_zero).ordinal []
          else
            branch (constructor_info st st.nat_suc).ordinal
              [ VLit (Nat (number - 1)) ]
      | _ when eta_record st data ->
          let info = datatype_info st data in
          let fields = ref [] in
          Array.iteri
            (fun field projection ->
              fields := project st scrutinee field projection :: !fields)
            info.projections;
          branch 0 !fields
      | VFlex (meta, _) -> VBlocked (id, spine_of all, meta)
      | VBlocked (_, _, blocker) -> VBlocked (id, spine_of all, blocker)
      | VRigid _ | VDef _ -> VBlocked (id, spine_of all, rigid)
      | _ -> raise (Internal "split on a non-data value"))

and instantiate st closure argument =
  enter st;
  let value = eval st (argument :: closure.env) closure.body in
  st.depth <- st.depth - 1;
  value

and apply st fn argument =
  match fn with
  | VLam (_, closure) -> instantiate st closure argument
  | VRigid (level, spine) -> VRigid (level, EApp argument :: spine)
  | VCon (constructor, fields) ->
      if constructor = st.nat_suc then
        match force st argument with
        | VLit (Nat number) -> VLit (Nat (checked_add number 1))
        | _ -> VCon (constructor, [ argument ])
      else VCon (constructor, argument :: fields)
  | VDef (id, spine) -> (
      match st.globals.(id).definition with
      | Function _ | Primitive _ ->
          apply_global st id (arguments_of (EApp argument :: spine))
      | _ -> VDef (id, EApp argument :: spine))
  | VFlex _ | VBlocked _ -> (
      match force st fn with
      | VFlex (meta, spine) -> VFlex (meta, EApp argument :: spine)
      | VBlocked (id, spine, blocker) ->
          VBlocked (id, EApp argument :: spine, blocker)
      | reduced -> apply st reduced argument)
  | VPi _ | VSort _ | VLit _ | VLevel _ ->
      raise (Internal "applied a value that is not a function")

and arguments_of spine =
  List.rev_map
    (function
      | EApp value -> value
      | EProj _ -> raise (Internal "projection in an argument spine"))
    spine

and project st record field projection =
  match record with
  | VCon (_, fields) -> field_at fields (List.length fields - 1 - field)
  | VRigid (level, spine) -> VRigid (level, EProj (field, projection) :: spine)
  | VDef (id, spine) -> VDef (id, EProj (field, projection) :: spine)
  | VFlex _ | VBlocked _ -> (
      match force st record with
      | VFlex (meta, spine) -> VFlex (meta, EProj (field, projection) :: spine)
      | VBlocked (id, spine, blocker) ->
          VBlocked (id, EProj (field, projection) :: spine, blocker)
      | reduced -> project st reduced field projection)
  | _ -> raise (Internal "projected a value that is not a record")

and apply_elim st value = function
  | EApp argument -> apply st value argument
  | EProj (field, projection) -> project st value field projection

and apply_spine st value spine =
  match spine with
  | [] -> value
  | elim :: rest -> apply_elim st (apply_spine st value rest) elim

and reapply st id spine =
  (* Run a stuck function again: leading applications, then the remainder. *)
  let rec split arguments = function
    | EApp value :: rest -> split (value :: arguments) rest
    | rest -> (List.rev arguments, rest)
  in
  let arguments, rest = split [] (List.rev spine) in
  List.fold_left (apply_elim st) (apply_global st id arguments) rest

and force st value =
  match value with
  | VFlex (meta, spine) -> (
      match st.metas.(meta).solution with
      | Some solution -> force st (apply_spine st solution spine)
      | None -> value)
  | VBlocked (id, spine, blocker) ->
      if blocker >= 0 then
        if st.metas.(blocker).solution = None then value
        else force st (reapply st id spine)
      else if blocker = undefined then
        match st.globals.(id).definition with
        | Function { tree = Some _; _ } -> force st (reapply st id spine)
        | _ -> value
      else value
  | VLevel (constant, atoms) ->
      if List.for_all (fun (atom, _) -> force st atom == atom) atoms then value
      else
        List.fold_left
          (fun level (atom, offset) ->
            level_maximum st level (level_shift st (force st atom) offset))
          (VLevel (constant, []))
          atoms
  | _ -> value

and level_view st value =
  match force st value with
  | VLevel (constant, atoms) -> (constant, atoms)
  | atom -> (0, [ (atom, 0) ])

and level_make constant atoms =
  let highest =
    List.fold_left (fun highest (_, offset) -> max highest offset) (-1) atoms
  in
  let constant = if constant > highest then constant else 0 in
  match atoms with
  | [ (atom, 0) ] when constant = 0 -> atom
  | _ -> VLevel (constant, atoms)

and level_shift st value offset =
  if offset = 0 then value
  else
    let constant, atoms = level_view st value in
    level_make (constant + offset)
      (List.map (fun (atom, existing) -> (atom, existing + offset)) atoms)

and level_successor st value = level_shift st value 1

and level_maximum st left right =
  let left_constant, left_atoms = level_view st left in
  let right_constant, right_atoms = level_view st right in
  let rec insert atoms atom offset =
    match atoms with
    | [] -> [ (atom, offset) ]
    | (other, existing) :: rest ->
        if same st unknown_level atom other then
          (other, max existing offset) :: rest
        else (other, existing) :: insert rest atom offset
  in
  let atoms =
    List.fold_left
      (fun atoms (atom, offset) -> insert atoms atom offset)
      left_atoms right_atoms
  in
  level_make (max left_constant right_constant) atoms

and same st level left right =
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
          (* Either side may be the one whose scope contains the other. *)
          not
            (assign st level left_meta left_spine (force st right)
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

and unify_eta st solving level constructor fields other constructor_left =
  let info = datatype_info st (constructor_info st constructor).datatype in
  let count = List.length fields in
  List.iteri
    (fun position field ->
      let index = count - 1 - position in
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

and invert st spine =
  match spine with
  | [] -> Some (0, [])
  | EApp argument :: rest -> (
      match invert st rest with
      | None -> None
      | Some (domain, map) -> (
          match force st argument with
          | VRigid (variable, []) when not (List.mem_assoc variable map) ->
              Some (domain + 1, (variable, domain) :: map)
          | _ -> None))
  | EProj _ :: _ -> None

and solve st level meta spine value left right =
  if not (assign st level meta spine value) then
    postpone st true level left right

(* Solve [meta spine := value] when the spine is a pattern and the value stays
   within the metavariable's scope. *)
and assign st level meta spine value =
  match invert st spine with
  | None -> false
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
        match List.assoc_opt variable map with
        | Some position ->
            rename_spine st meta domain codomain map
              (Var (domain - position - 1))
              spine
        | None -> raise Exit)
    | VFlex (other, spine) ->
        if other = meta then raise Mismatch;
        rename_spine st meta domain codomain map (Meta other) spine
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

and level_term constant atoms =
  let rec successor term count =
    if count = 0 then term else successor (App (Def level_suc, term)) (count - 1)
  in
  let parts =
    (if constant > 0 || atoms = [] then [ successor (Def level_zero) constant ]
     else [])
    @ List.map (fun (atom, offset) -> successor atom offset) atoms
  in
  match parts with
  | first :: rest ->
      List.fold_left
        (fun left right -> App (App (Def level_max, left), right))
        first rest
  | [] -> Def level_zero

let rec quote st level value =
  enter st;
  let term =
    match force st value with
    | VRigid (variable, spine) ->
        quote_spine st level (Var (level - variable - 1)) spine
    | VFlex (meta, spine) -> quote_spine st level (Meta meta) spine
    | VDef (id, spine) | VBlocked (id, spine, _) ->
        quote_spine st level (Def id) spine
    | VCon (constructor, fields) ->
        List.fold_right
          (fun field head -> App (head, quote st level field))
          fields (Con constructor)
    | VLam (binder, closure) ->
        Lam
          ( binder,
            quote st (level + 1) (instantiate st closure (VRigid (level, [])))
          )
    | VPi (binder, type_, closure) ->
        Pi
          ( binder,
            quote st level type_,
            quote st (level + 1) (instantiate st closure (VRigid (level, [])))
          )
    | VSort (VUniverse sort) -> Sort (Universe (quote st level sort))
    | VSort (VProposition sort) -> Sort (Proposition (quote st level sort))
    | VSort (VOmega sort) -> Sort (Omega sort)
    | VLit literal -> Lit literal
    | VLevel (constant, atoms) ->
        level_term constant
          (List.map (fun (atom, offset) -> (quote st level atom, offset)) atoms)
  in
  st.depth <- st.depth - 1;
  term

and quote_spine st level head spine =
  match spine with
  | [] -> head
  | EApp argument :: rest ->
      let fn = quote_spine st level head rest in
      App (fn, quote st level argument)
  | EProj (field, projection) :: rest ->
      Proj (quote_spine st level head rest, field, projection)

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

let rec free_in index = function
  | Var other -> index = other
  | Def _ | Con _ | Meta _ | Lit _ -> false
  | Lam (_, body) -> free_in (index + 1) body
  | Pi (_, domain, body) -> free_in index domain || free_in (index + 1) body
  | App (fn, argument) -> free_in index fn || free_in index argument
  | Proj (record, _, _) -> free_in index record
  | Sort (Universe level | Proposition level) -> free_in index level
  | Sort (Omega _) -> false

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

(* Display. Operators print in mixfix form when fully applied. *)
let subscript number =
  let digits = string_of_int number in
  String.concat ""
    (List.init (String.length digits) (fun index ->
         let digit = Char.code digits.[index] - Char.code '0' in
         Printf.sprintf "\xe2\x82%c" (Char.chr (0x80 + digit))))

let rec closed_level = function
  | Def id when id = level_zero -> Some 0
  | App (Def id, level) when id = level_suc ->
      Option.map (fun level -> level + 1) (closed_level level)
  | _ -> None

let rec spine_view arguments = function
  | App (fn, argument) -> spine_view (argument :: arguments) fn
  | head -> (head, arguments)

let short_name name =
  match String.rindex_opt name '.' with
  | Some index when index + 1 < String.length name ->
      String.sub name (index + 1) (String.length name - index - 1)
  | _ -> name

let print st names term =
  let buffer = Buffer.create 64 in
  let add text = Buffer.add_string buffer text in
  let fresh names name =
    let name = if name = "" then "_" else name in
    if name = "_" || not (List.mem name names) then name
    else
      let rec choose suffix =
        let candidate = name ^ subscript suffix in
        if List.mem candidate names then choose (suffix + 1) else candidate
      in
      choose 1
  in
  (* precedence: 0 binder body, 1 operator argument, 2 application argument *)
  let rec go names precedence term =
    if Buffer.length buffer > 65536 then add "…"
    else
      match term with
      | Var index -> (
          match List.nth_opt names index with
          | Some name -> add name
          | None -> add ("@" ^ string_of_int index))
      | Def id | Con id -> add (short_name (global st id).name)
      | Meta id -> add ("_" ^ string_of_int id)
      | Lit (Nat number) -> add (string_of_int number)
      | Lit (Text text) -> add (Printf.sprintf "%S" text)
      | Lit (Character code) -> add (Printf.sprintf "'\\x%x'" code)
      | Sort (Universe level) -> sort names precedence "Set" level
      | Sort (Proposition level) -> sort names precedence "Prop" level
      | Sort (Omega level) ->
          add "Setω";
          if level > 0 then add (subscript level)
      | Lam (binder, body) ->
          let name = fresh names binder.name in
          parenthesize precedence 0 (fun () ->
              add "λ ";
              if binder.visibility = Implicit then add "{";
              add name;
              if binder.visibility = Implicit then add "}";
              add " → ";
              go (name :: names) 0 body)
      | Pi (binder, domain, codomain) ->
          parenthesize precedence 0 (fun () ->
              if binder.irrelevant then add ".";
              if binder.visibility = Explicit && not (free_in 0 codomain) then (
                go names 1 domain;
                add " → ";
                go ("_" :: names) 0 codomain)
              else
                let name = fresh names binder.name in
                let opening, closing =
                  match binder.visibility with
                  | Explicit -> ("(", ")")
                  | Implicit -> ("{", "}")
                  | Instance -> ("⦃ ", " ⦄")
                in
                add opening;
                add name;
                add " : ";
                go names 0 domain;
                add closing;
                add " → ";
                go (name :: names) 0 codomain)
      | Proj (record, _, projection) ->
          parenthesize precedence 2 (fun () ->
              add (short_name (global st projection).name);
              add " ";
              go names 2 record)
      | App _ -> (
          let head, arguments = spine_view [] term in
          let name =
            match head with
            | Def id | Con id -> Some (short_name (global st id).name)
            | _ -> None
          in
          match name with
          | Some name
            when String.contains name '_' && name <> "_"
                 && operator names precedence name arguments ->
              ()
          | _ ->
              parenthesize precedence 2 (fun () ->
                  go names 2 head;
                  List.iter
                    (fun argument ->
                      add " ";
                      go names 3 argument)
                    arguments))
  and sort names precedence name level =
    match closed_level level with
    | Some 0 -> add name
    | Some level -> add (name ^ subscript level)
    | None ->
        parenthesize precedence 2 (fun () ->
            add name;
            add " ";
            go names 3 level)
  and operator names precedence name arguments =
    (* Fill the trailing holes; implicit leading arguments are not shown. *)
    let parts = String.split_on_char '_' name in
    let holes = List.length parts - 1 in
    let count = List.length arguments in
    if count < holes then false
    else
      let rec drop count list =
        if count = 0 then list else drop (count - 1) (List.tl list)
      in
      let arguments = ref (drop (count - holes) arguments) in
      parenthesize precedence 1 (fun () ->
          let first = ref true in
          List.iteri
            (fun index part ->
              if part <> "" then (
                if not !first then add " ";
                add part;
                first := false);
              if index < holes then (
                if not !first then add " ";
                go names 2 (List.hd !arguments);
                arguments := List.tl !arguments;
                first := false))
            parts);
      true
  and parenthesize precedence level body =
    if precedence > level then (
      add "(";
      body ();
      add ")")
    else body ()
  in
  go names 0 term;
  Buffer.contents buffer
