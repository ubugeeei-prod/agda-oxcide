open Core
module Names = Scope.Names

type universe = Set_name | Prop_name | Omega_name

type entity =
  | Global of int * int
  | Constructors of int list
  | Generalizable of int
  | Sort_name of universe

type diagnostic = {
  path : string;
  start : int;
  length : int;
  line : int;
  column : int;
  message : string;
}

exception Error of diagnostic

type generalizable = {
  variable : string;
  variable_tokens : Lex.t;
  variable_path : string;
  variable_scope : entity Scope.t;
  variable_type : Parse.expr;
}

type module_state = Checking | Checked of entity Scope.t

type ctx = {
  level : int;
  env : value list;
  types : value list;
  names : string list;
  binders : binder list;
  telescope : term Lazy.t list;
  bound : bool list;
}

type goal = { goal_core : Core.t; goal_ctx : ctx; goal_type : value }

type session = {
  core : Core.t;
  load : string -> (string * string) option;
  modules : (string, module_state) Hashtbl.t;
  builtins : (string, int) Hashtbl.t;
  mutable generalizables : generalizable array;
  mutable generalizable_count : int;
  mutable definitions : int;
  irrelevant : (int, unit) Hashtbl.t;
  solve : (goal -> Parse.expr -> term option) option;
}

type pattern =
  | P_var of string * int
  | P_wild
  | P_con of int list * arg_pattern list * int
  | P_dot of Parse.expr
  | P_absurd of int
  | P_as of string * int * pattern

and arg_pattern = {
  visibility : visibility;
  argument : string option;
  pattern : pattern;
  origin : int;
}

type node = {
  token : int;
  patterns : arg_pattern list;
  with_patterns : pattern list;
  rewrites : Parse.expr list;
  withs : Parse.with_expr list;
  body : Parse.expr option;
  where_ : Parse.declaration list option;
  mutable children : node list;
  mutable used : bool;
}

type binding = { name : string; slot : int; token : int }
type rhs = { node : node; rewrites : Parse.expr list }

type row = {
  rhs : rhs;
  active : (pattern * int) list;
  bindings : binding list;
  dots : (Parse.expr * int) list;
  rest : arg_pattern list;
}

type exposed = {
  exposed_slot : int;
  exposed_visibility : visibility;
  exposed_name : string;
}

type problem = {
  ctx : ctx;
  flexible : int;
  target : value;
  rows : row list;
  exposed : exposed list;
  equations : binding list;
  owner : int;
  owner_token : int;
}

type obligation = {
  obligation_ctx : ctx;
  obligation_meta : value;
  obligation_type : value;
  obligation_token : int;
}

type state = {
  session : session;
  core : Core.t;
  path : string;
  tokens : Lex.t;
  mutable scope : entity Scope.t;
  mutable exports : entity Scope.t;
  mutable fixities : Mixfix.fixity Names.t;
  mutable pending : (int * int) list;
  mutable group : (int * int) list;
  mutable defined : string list;
  mutable declared : string list;
  mutable private_ : bool;
  mutable safe : bool;
  mutable without_k : bool;
  mutable qualifier : string;
  mutable nesting : int;
  mutable auxiliaries : int;
  mutable obligations : obligation list;
  mutable erasing : int;
  root : bool;
}

type unification = Unified of ctx | Impossible | Stuck of string

let empty_ctx =
  {
    level = 0;
    env = [];
    types = [];
    names = [];
    binders = [];
    telescope = [];
    bound = [];
  }

let fail e token message =
  let position = Lex.token e.tokens token in
  raise
    (Error
       {
         path = e.path;
         start = position.#start;
         length = position.#length;
         line = position.#line;
         column = position.#column;
         message;
       })

let text e token = Lex.text e.tokens token
let unsupported e token feature = fail e token ("unsupported: " ^ feature)

let bind e ctx name binder type_ =
  {
    level = ctx.level + 1;
    env = VRigid (ctx.level, []) :: ctx.env;
    types = type_ :: ctx.types;
    names = name :: ctx.names;
    binders = binder :: ctx.binders;
    telescope = lazy (Core.quote e.core ctx.level type_) :: ctx.telescope;
    bound = true :: ctx.bound;
  }

let define e ctx name binder type_ value =
  {
    level = ctx.level + 1;
    env = value :: ctx.env;
    types = type_ :: ctx.types;
    names = name :: ctx.names;
    binders = binder :: ctx.binders;
    telescope = lazy (Core.quote e.core ctx.level type_) :: ctx.telescope;
    bound = false :: ctx.bound;
  }

let eval e ctx term = Core.eval e.core ctx.env term
let quote e ctx value = Core.quote e.core ctx.level value
let display ctx = List.map (fun (binder : binder) -> binder.name) ctx.binders
let show e ctx value = Core.print e.core (display ctx) (quote e ctx value)
let show_term e ctx term = Core.print e.core (display ctx) term
let slot_value ctx slot = List.nth ctx.env (ctx.level - 1 - slot)
let slot_type ctx slot = List.nth ctx.types (ctx.level - 1 - slot)

let meta_term ctx id =
  let rec go index = function
    | [] -> Meta id
    | bound :: rest ->
        let fn = go (index + 1) rest in
        if bound then App (fn, Var index) else fn
  in
  go 0 ctx.bound

let fresh_meta e ctx = meta_term ctx (Core.fresh_meta e.core)

let rec local index name = function
  | [] -> -1
  | candidate :: rest ->
      if String.equal candidate name then index else local (index + 1) name rest

let hide names ctx =
  if names = [] then ctx
  else
    {
      ctx with
      names =
        List.map
          (fun name -> if List.mem name names then "" else name)
          ctx.names;
    }

(* Re-evaluate a value after slots were instantiated: variables that now have
   definitions are replaced by them. *)
let refresh e ctx value =
  Core.eval e.core ctx.env (Core.quote e.core ctx.level value)

let refine e ctx ~flexible slot value =
  let index = ctx.level - 1 - slot in
  let env = List.mapi (fun i v -> if i = index then value else v) ctx.env in
  let bound = List.mapi (fun i b -> if i = index then false else b) ctx.bound in
  let renew value = Core.eval e.core env (Core.quote e.core ctx.level value) in
  let recent = ctx.level - flexible in
  let renew_recent values =
    List.mapi (fun i value -> if i < recent then renew value else value) values
  in
  { ctx with env = renew_recent env; types = renew_recent ctx.types; bound }

let mentions e ctx slot value =
  Core.free_in (ctx.level - 1 - slot) (Core.quote e.core ctx.level value)

let arguments_of_spine spine =
  List.rev_map
    (function EApp value -> value | EProj _ -> raise (Internal "projection"))
    spine

let rec take count list =
  if count = 0 then []
  else
    match list with [] -> [] | head :: rest -> head :: take (count - 1) rest

let rec drop count list =
  if count = 0 then list
  else match list with [] -> [] | _ :: rest -> drop (count - 1) rest

let instantiate_pi e type_ argument =
  match Core.force e.core type_ with
  | VPi (_, _, closure) -> Core.instantiate e.core closure argument
  | _ -> raise (Internal "expected a function type")

let datatype_of e id =
  match (Core.global e.core id).definition with
  | Datatype info -> Some info
  | _ -> None

let constructor_of e id =
  match (Core.global e.core id).definition with
  | Constructor info -> info
  | _ -> raise (Internal "expected a constructor")

(* Scope access. *)

let components e (expr : Parse.expr) =
  let rec collect token =
    if token > expr.last then [] else text e token :: collect (token + 2)
  in
  collect expr.first

let find_entity e (expr : Parse.expr) =
  if expr.first = expr.last then
    Option.map
      (fun (entry : entity Scope.entry) -> entry.entity)
      (Scope.find e.scope (text e expr.first))
  else
    let parts = components e expr in
    let rec split = function
      | [] -> ([], "")
      | [ name ] -> ([], name)
      | head :: rest ->
          let path, name = split rest in
          (head :: path, name)
    in
    let path, name = split parts in
    match Scope.find_module e.scope path with
    | None -> None
    | Some scope ->
        Option.map
          (fun (entry : entity Scope.entry) -> entry.entity)
          (Scope.find scope name)

let pending_fixity e name =
  match Names.find_opt name e.fixities with
  | Some fixity -> fixity
  | None -> Mixfix.default_fixity

let declare e name entity =
  let entry = { Scope.entity; fixity = pending_fixity e name } in
  let entry =
    match (entity, Scope.find e.scope name) with
    | Constructors added, Some { entity = Constructors existing; _ } ->
        {
          entry with
          entity =
            Constructors
              (added @ List.filter (fun id -> not (List.mem id added)) existing);
        }
    | _ -> entry
  in
  e.scope <- Scope.add e.scope name entry;
  if not e.private_ then
    e.exports <-
      Scope.add e.exports name { Scope.entity; fixity = entry.fixity };
  e.defined <- name :: e.defined;
  e.declared <- name :: e.declared

let qualified e name =
  if e.qualifier = "" then name else e.qualifier ^ "." ^ name

(* Operators. *)

let classify e ctx (atom : Parse.expr) =
  match atom.form with
  | Parse.Ident when atom.first = atom.last ->
      let name = text e atom.first in
      if local 0 name ctx.names >= 0 then Mixfix.Atom atom
      else if Scope.find e.scope name <> None then Mixfix.Atom atom
      else
        let notations = Scope.notations e.scope name in
        let locals =
          List.filter_map
            (fun candidate ->
              if String.contains candidate '_' then
                match Mixfix.notation candidate Mixfix.default_fixity with
                | Some notation
                  when Array.exists (String.equal name) notation.parts ->
                    Some notation
                | _ -> None
              else None)
            ctx.names
        in
        if notations = [] && locals = [] then Mixfix.Atom atom
        else Mixfix.Part (atom, name, locals @ notations)
  | _ -> Mixfix.Atom atom

let resolve_operators e ctx (atoms : Parse.expr list) =
  let tokens = Array.of_list (List.map (classify e ctx) atoms) in
  match Mixfix.resolve tokens with
  | Ok tree -> tree
  | Error position ->
      let atom =
        match tokens.(position) with
        | Mixfix.Atom atom | Mixfix.Part (atom, _, _) -> atom
      in
      fail e atom.first "could not parse this operator application"

let tree_of e ctx (expr : Parse.expr) =
  match expr.form with
  | Parse.Raw_app atoms -> resolve_operators e ctx atoms
  | _ -> Mixfix.Leaf expr

let tree_token (tree : Parse.expr Mixfix.tree) =
  let rec first = function
    | Mixfix.Leaf (atom : Parse.expr) -> atom.first
    | Mixfix.Apply (head, _) -> first head
    | Mixfix.Operator (_, (origin : Parse.expr), arguments) -> (
        match arguments with
        | argument :: _ -> min origin.first (first argument)
        | [] -> origin.first)
  in
  first tree

(* Literals. *)

let nat_literal e token =
  match int_of_string_opt (text e token) with
  | Some number when number >= 0 -> number
  | _ -> fail e token "natural literal is outside the supported range"

let builtin e name = Hashtbl.find_opt e.session.builtins name

(* Checked equality with an Agda-style mismatch report. *)
let unify e ctx token inferred expected =
  Core.set_origin e.core token;
  try Core.equate e.core ctx.level inferred expected
  with Mismatch ->
    fail e token
      (Printf.sprintf "%s !=< %s" (show e ctx inferred) (show e ctx expected))

let rec term_has_meta = function
  | Meta _ -> true
  | Var _ | Def _ | Con _ | Lit _ | Sort (Omega _) -> false
  | Lam (_, body) -> term_has_meta body
  | Pi (_, domain, body) -> term_has_meta domain || term_has_meta body
  | App (fn, argument) -> term_has_meta fn || term_has_meta argument
  | Proj (record, _, _) -> term_has_meta record
  | Sort (Universe level | Proposition level) -> term_has_meta level

let sort_has_meta e level = function
  | VUniverse value | VProposition value ->
      term_has_meta (Core.quote e.core level value)
  | VOmega _ -> false

(* The sort of a function type. A codomain level that is still a metavariable
   mentions the bound variable only because metavariables are applied to every
   variable in scope; it is equated with one that cannot mention it. *)
let function_sort e ctx domain codomain =
  let core = e.core in
  let codomain =
    match codomain with
    | (VUniverse level | VProposition level)
      when term_has_meta (Core.quote core (ctx.level + 1) level) -> (
        let outer = eval e ctx (fresh_meta e ctx) in
        let depth = Core.depth core in
        match Core.equate core (ctx.level + 1) level outer with
        | () -> (
            match codomain with
            | VProposition _ -> VProposition outer
            | _ -> VUniverse outer)
        | exception Mismatch ->
            Core.restore_depth core depth;
            codomain)
    | codomain -> codomain
  in
  Core.pi_sort core ctx.level domain codomain

(* The type of a neutral value, read from its head and eliminations. Lambdas
   and constructors have no inferable type here. *)
let rec type_of e ctx value =
  match Core.force e.core value with
  | VRigid (variable, spine) ->
      if variable >= ctx.level then None
      else
        spine_type e (slot_type ctx variable)
          (VRigid (variable, []))
          (List.rev spine)
  | VDef (id, _) when id = Core.erased -> None
  | VDef (id, spine) | VBlocked (id, spine, _) ->
      spine_type e (Core.global e.core id).type_value
        (Core.eval e.core [] (Def id))
        (List.rev spine)
  | VSort sort -> Some (VSort (Core.successor_sort e.core sort))
  | VLevel _ -> Some (VDef (Core.level_type, []))
  | VLit (Nat _) -> Option.map (fun nat -> VDef (nat, [])) (builtin e "NATURAL")
  | VPi (binder, domain, closure) -> (
      match Option.map (Core.force e.core) (type_of e ctx domain) with
      | Some (VSort domain_sort) -> (
          let inner = bind e ctx "" binder domain in
          let codomain =
            Core.instantiate e.core closure (VRigid (ctx.level, []))
          in
          match Option.map (Core.force e.core) (type_of e inner codomain) with
          | Some (VSort codomain_sort)
            when sort_has_meta e (ctx.level + 1) codomain_sort ->
              None
          | Some (VSort codomain_sort) ->
              Some
                (VSort (Core.pi_sort e.core ctx.level domain_sort codomain_sort))
          | _ -> None)
      | _ -> None)
  | VFlex _ | VLam _ | VCon _ | VLit _ -> None

and spine_type e type_ head = function
  | [] -> Some type_
  | EApp argument :: rest -> (
      match Core.force e.core type_ with
      | VPi (_, _, closure) ->
          spine_type e
            (Core.instantiate e.core closure argument)
            (Core.apply e.core head argument)
            rest
      | _ -> None)
  | EProj (field, projection) :: rest -> (
      match Core.force e.core type_ with
      | VDef (data, spine) -> (
          match datatype_of e data with
          | Some ({ record = true; _ } as info) -> (
              let parameters =
                take info.parameters (arguments_of_spine spine)
              in
              let constructor =
                ref
                  (List.fold_left (instantiate_pi e)
                     (Core.global e.core info.constructors.(0)).type_value
                     parameters)
              in
              for index = 0 to field - 1 do
                constructor :=
                  instantiate_pi e !constructor
                    (Core.project e.core head index info.projections.(index))
              done;
              match Core.force e.core !constructor with
              | VPi (_, domain, _) ->
                  spine_type e domain
                    (Core.project e.core head field projection)
                    rest
              | _ -> None)
          | _ -> None)
      | _ -> None)

(* A metavariable inserted for an argument of a known type. Once it is solved,
   the type of its solution must agree with that type; this is what determines
   universe levels such as the [a] in [{A : Set a}]. *)
let typed_meta e ctx token type_ =
  let term = fresh_meta e ctx in
  e.obligations <-
    {
      obligation_ctx = ctx;
      obligation_meta = eval e ctx term;
      obligation_type = type_;
      obligation_token = token;
    }
    :: e.obligations;
  term

let settle e =
  let progress = ref true in
  while !progress do
    let solved = Core.solved_count e.core in
    let pending = List.rev e.obligations in
    e.obligations <- [];
    List.iter
      (fun obligation ->
        match Core.force e.core obligation.obligation_meta with
        | VFlex _ -> e.obligations <- obligation :: e.obligations
        | solution -> (
            match type_of e obligation.obligation_ctx solution with
            | Some inferred ->
                unify e obligation.obligation_ctx obligation.obligation_token
                  inferred obligation.obligation_type
            | None ->
                (* Not inferable yet when the solution still has unsolved
                   parts; try again after more is known. *)
                if
                  term_has_meta
                    (Core.quote e.core obligation.obligation_ctx.level solution)
                then e.obligations <- obligation :: e.obligations))
      pending;
    progress := Core.solved_count e.core <> solved && e.obligations <> []
  done

type head =
  | Head_term of term * value
  | Head_constructors of int list
  | Head_sort of universe

type argument = {
  arg_visibility : visibility;
  arg_name : string option;
  arg_tree : Parse.expr Mixfix.tree;
}

let argument_of e (tree : Parse.expr Mixfix.tree) =
  match tree with
  | Mixfix.Leaf { form = Parse.Braces inner; _ } -> (
      match inner.form with
      | Parse.Named (name, value) ->
          {
            arg_visibility = Implicit;
            arg_name = Some (text e name);
            arg_tree = Mixfix.Leaf value;
          }
      | _ ->
          {
            arg_visibility = Implicit;
            arg_name = None;
            arg_tree = Mixfix.Leaf inner;
          })
  | Mixfix.Leaf { form = Parse.Double_braces inner; _ } -> (
      match inner.form with
      | Parse.Named (name, value) ->
          {
            arg_visibility = Instance;
            arg_name = Some (text e name);
            arg_tree = Mixfix.Leaf value;
          }
      | _ ->
          {
            arg_visibility = Instance;
            arg_name = None;
            arg_tree = Mixfix.Leaf inner;
          })
  | _ -> { arg_visibility = Explicit; arg_name = None; arg_tree = tree }

let subscript_level name prefix =
  (* [Set₁₂] spells a universe level in subscript digits. *)
  let size = String.length prefix in
  if String.length name <= size || String.sub name 0 size <> prefix then None
  else
    let rec digits position level =
      if position = String.length name then Some level
      else if
        position + 2 < String.length name
        && name.[position] = '\xe2'
        && name.[position + 1] = '\x82'
        && Char.code name.[position + 2] >= 0x80
        && Char.code name.[position + 2] <= 0x89
        && level < 1_000_000
      then
        digits (position + 3)
          ((level * 10) + Char.code name.[position + 2] - 0x80)
      else None
    in
    digits size 0

let closed_level_term level =
  let rec go term count =
    if count = 0 then term else go (App (Def Core.level_suc, term)) (count - 1)
  in
  go (Def Core.level_zero) level

let closed_level level = VLevel (level, [])

let global_reference e ctx id prefix =
  let global = Core.global e.core id in
  let prefix = min prefix ctx.level in
  let term = ref (Def id) in
  let type_ = ref global.type_value in
  for slot = 0 to prefix - 1 do
    term := App (!term, Var (ctx.level - 1 - slot));
    type_ := instantiate_pi e !type_ (slot_value ctx slot)
  done;
  (!term, !type_)

let local_declarations :
    (state ->
    ctx ->
    Parse.declaration list ->
    (ctx -> term * value) ->
    term * value)
    ref =
  ref (fun _ _ _ _ -> raise (Internal "local declarations are not installed"))

let extended_lambda : (state -> ctx -> Parse.expr -> value -> term) ref =
  ref (fun _ _ _ _ -> raise (Internal "extended lambdas are not installed"))

let verify_candidate : (state -> ctx -> term -> value -> bool) ref =
  ref (fun _ _ _ _ -> false)

let rec check e ctx (expr : Parse.expr) expected =
  Core.tick e.core;
  Core.set_origin e.core expr.first;
  match expr.form with
  | Parse.Paren inner -> check e ctx inner expected
  | Parse.Lambda (bindings, body) ->
      check_lambda e ctx expr.first (lambda_names e bindings) body expected
  | Parse.Question -> (
      (* A goal is never success by itself. A solver may propose a term; it
         is accepted only after the kernel checker confirms its type. *)
      match e.session.solve with
      | None -> fail e expr.first "unsolved goal"
      | Some solve -> (
          match
            solve
              { goal_core = e.core; goal_ctx = ctx; goal_type = expected }
              expr
          with
          | Some term when !verify_candidate e ctx term expected -> term
          | _ -> fail e expr.first "unsolved goal"))
  | Parse.Let (declarations, body) ->
      fst
        (!local_declarations e ctx declarations (fun ctx ->
             (check e ctx body expected, expected)))
  | _ -> (
      match Core.force e.core expected with
      | VPi (binder, domain, closure) when binder.visibility <> Explicit ->
          let inner = bind e ctx "" binder domain in
          Lam
            ( binder,
              check e inner expr
                (Core.instantiate e.core closure (VRigid (ctx.level, []))) )
      | expected -> (
          match expr.form with
          | Parse.Underscore -> typed_meta e ctx expr.first expected
          | Parse.Absurd_lambda _ | Parse.Ext_lambda _ ->
              !extended_lambda e ctx expr expected
          | Parse.Record_expr fields -> check_record e ctx expr fields expected
          | Parse.Ident | Parse.Raw_app _ ->
              check_tree e ctx (tree_of e ctx expr) expected
          | _ ->
              let term, inferred = infer e ctx expr in
              let term, inferred = insert_implicit e ctx term inferred in
              unify e ctx expr.first inferred expected;
              term))

and lambda_names e (bindings : Parse.binding list) =
  List.concat_map
    (fun (binding : Parse.binding) ->
      List.map
        (fun name ->
          (name, binding.visibility, binding.type_, binding.irrelevant))
        binding.names)
    bindings
  |> List.map (fun (name, visibility, type_, irrelevant) ->
         let visibility =
           match visibility with
           | Parse.Explicit -> Explicit
           | Parse.Implicit -> Implicit
           | Parse.Instance -> Instance
         in
         let spelling =
           if (Lex.token e.tokens name).#kind = Lex.Underscore then "_"
           else text e name
         in
         (name, spelling, visibility, type_, irrelevant))

and check_lambda e ctx token names body expected =
  match names with
  | [] -> check e ctx body expected
  | (name, spelling, visibility, annotation, _) :: rest -> (
      match Core.force e.core expected with
      | VPi (binder, domain, closure) ->
          if binder.visibility = visibility then (
            (match annotation with
            | Some annotation ->
                let type_, _ = check_type e ctx annotation in
                unify e ctx name (eval e ctx type_) domain
            | None -> ());
            let inner =
              bind e ctx
                (if spelling = "_" then "" else spelling)
                { binder with name = spelling }
                domain
            in
            Lam
              ( { binder with name = spelling },
                check_lambda e inner token rest body
                  (Core.instantiate e.core closure (VRigid (ctx.level, []))) ))
          else if binder.visibility <> Explicit then
            let inner = bind e ctx "" binder domain in
            Lam
              ( binder,
                check_lambda e inner token names body
                  (Core.instantiate e.core closure (VRigid (ctx.level, []))) )
          else
            fail e name "this binder is hidden but the expected argument is not"
      | VFlex _ ->
          let domain = eval e ctx (fresh_meta e ctx) in
          let binder = { name = spelling; visibility; irrelevant = false } in
          let inner = bind e ctx "" binder domain in
          let codomain = fresh_meta e inner in
          unify e ctx name
            (VPi (binder, domain, { env = ctx.env; body = codomain }))
            expected;
          check_lambda e ctx token names body expected
      | other ->
          fail e name ("a lambda cannot have the type " ^ show e ctx other))

and insert_implicit e ctx term type_ =
  match Core.force e.core type_ with
  | VPi (binder, _, closure)
    when binder.visibility = Implicit && binder.irrelevant ->
      insert_implicit e ctx
        (App (term, Def Core.erased))
        (Core.instantiate e.core closure (VDef (Core.erased, [])))
  | VPi (binder, domain, closure) when binder.visibility = Implicit ->
      let meta = typed_meta e ctx (Core.origin e.core) domain in
      insert_implicit e ctx
        (App (term, meta))
        (Core.instantiate e.core closure (eval e ctx meta))
  | VPi (binder, _, _) when binder.visibility = Instance ->
      unsupported e (Core.origin e.core) "instance argument resolution"
  | type_ -> (term, type_)

and check_type e ctx (expr : Parse.expr) =
  Core.set_origin e.core expr.first;
  match expr.form with
  | Parse.Paren inner -> check_type e ctx inner
  | Parse.Pi (bindings, body) -> pi_type e ctx (lambda_names e bindings) body
  | Parse.Arrow (domain, codomain) ->
      (* [.A → B] is a function whose argument is irrelevant. *)
      let domain, irrelevant =
        match domain.form with
        | Parse.Dot inner -> (inner, true)
        | _ -> (domain, false)
      in
      let domain_term, domain_sort = check_type e ctx domain in
      let binder = { (Core.explicit "_") with irrelevant } in
      let inner = bind e ctx "" binder (eval e ctx domain_term) in
      let codomain_term, codomain_sort = check_type e inner codomain in
      ( Pi (binder, domain_term, codomain_term),
        function_sort e ctx domain_sort codomain_sort )
  | _ -> (
      let term, type_ = infer e ctx expr in
      let term, type_ = insert_implicit e ctx term type_ in
      match Core.force e.core type_ with
      | VSort sort -> (term, sort)
      | VFlex _ ->
          let sort = VUniverse (eval e ctx (fresh_meta e ctx)) in
          unify e ctx expr.first type_ (VSort sort);
          (term, sort)
      | other -> fail e expr.first (show e ctx other ^ " is not a sort"))

and pi_type e ctx names body =
  match names with
  | [] -> check_type e ctx body
  | (name, spelling, visibility, annotation, irrelevant) :: rest ->
      Core.set_origin e.core name;
      let domain_term, domain_sort =
        match annotation with
        | Some annotation -> check_type e ctx annotation
        | None ->
            let sort = VUniverse (eval e ctx (fresh_meta e ctx)) in
            (typed_meta e ctx name (VSort sort), sort)
      in
      let binder = { name = spelling; visibility; irrelevant } in
      let inner =
        bind e ctx
          (if spelling = "_" then "" else spelling)
          binder (eval e ctx domain_term)
      in
      let codomain_term, codomain_sort = pi_type e inner rest body in
      ( Pi (binder, domain_term, codomain_term),
        function_sort e ctx domain_sort codomain_sort )

and infer e ctx (expr : Parse.expr) =
  Core.tick e.core;
  Core.set_origin e.core expr.first;
  match expr.form with
  | Parse.Paren inner -> infer e ctx inner
  | Parse.Ident | Parse.Raw_app _ -> infer_tree e ctx (tree_of e ctx expr)
  | Parse.Literal -> (
      match (Lex.token e.tokens expr.first).#kind with
      | Lex.Decimal -> (
          match builtin e "NATURAL" with
          | Some nat -> (Lit (Nat (nat_literal e expr.first)), VDef (nat, []))
          | None ->
              fail e expr.first
                "natural literals need the NATURAL builtin (Agda.Builtin.Nat)")
      | _ -> unsupported e expr.first "string and character literals")
  | Parse.Pi _ | Parse.Arrow _ ->
      let term, sort = check_type e ctx expr in
      (term, VSort sort)
  | Parse.Underscore ->
      let type_ = fresh_meta e ctx in
      (fresh_meta e ctx, eval e ctx type_)
  | Parse.Lambda (bindings, body) ->
      infer_lambda e ctx (lambda_names e bindings) body
  | Parse.Let (declarations, body) ->
      !local_declarations e ctx declarations (fun ctx -> infer e ctx body)
  | Parse.Question -> fail e expr.first "unsolved goal"
  | Parse.Absurd_lambda _ | Parse.Ext_lambda _ ->
      fail e expr.first "a pattern-matching lambda needs an expected type"
  | Parse.Record_expr _ ->
      fail e expr.first "a record expression needs an expected record type"
  | Parse.Braces _ | Parse.Double_braces _ | Parse.Named _ ->
      fail e expr.first "a hidden argument is not expected here"
  | Parse.Dot _ | Parse.As _ | Parse.Absurd | Parse.Ellipsis ->
      fail e expr.first "this pattern syntax is not an expression"

and infer_lambda e ctx names body =
  match names with
  | [] -> infer e ctx body
  | (name, spelling, visibility, annotation, irrelevant) :: rest ->
      Core.set_origin e.core name;
      let domain_term =
        match annotation with
        | Some annotation -> fst (check_type e ctx annotation)
        | None -> fresh_meta e ctx
      in
      let domain = eval e ctx domain_term in
      let binder = { name = spelling; visibility; irrelevant } in
      let inner =
        bind e ctx (if spelling = "_" then "" else spelling) binder domain
      in
      let body_term, body_type = infer_lambda e inner rest body in
      ( Lam (binder, body_term),
        VPi (binder, domain, { env = ctx.env; body = quote e inner body_type })
      )

and relevant_use e ctx token index =
  if e.erasing = 0 && (List.nth ctx.binders index).irrelevant then
    fail e token
      (Printf.sprintf
         "%s is irrelevant, so it cannot be used in a relevant position"
         (List.nth ctx.names index))

and head_of_entity e ctx token = function
  | Global (id, prefix) ->
      if e.erasing = 0 && Hashtbl.mem e.session.irrelevant id then
        fail e token
          "this projection of an irrelevant field can only be used in an \
           irrelevant position";
      let term, type_ = global_reference e ctx id prefix in
      Head_term (term, type_)
  | Constructors ids -> Head_constructors ids
  | Sort_name universe -> Head_sort universe
  | Generalizable _ ->
      fail e token
        "a generalizable variable can only be used in a type signature"

and head_of_name e ctx token name =
  let index = local 0 name ctx.names in
  if index >= 0 then (
    relevant_use e ctx token index;
    Head_term (Var index, List.nth ctx.types index))
  else
    match Scope.find e.scope name with
    | Some entry -> head_of_entity e ctx token entry.entity
    | None -> fail e token ("not in scope: " ^ name)

and head_of_atom e ctx (atom : Parse.expr) =
  match atom.form with
  | Parse.Ident when atom.first = atom.last -> (
      let name = text e atom.first in
      let index = local 0 name ctx.names in
      if index >= 0 then (
        relevant_use e ctx atom.first index;
        Some (Head_term (Var index, List.nth ctx.types index)))
      else
        match Scope.find e.scope name with
        | Some entry -> Some (head_of_entity e ctx atom.first entry.entity)
        | None -> (
            let sort prefix universe =
              match
                (subscript_level name prefix, Scope.find e.scope prefix)
              with
              | Some level, Some { entity = Sort_name found; _ }
                when found = universe ->
                  Some level
              | _ -> None
            in
            match (sort "Set" Set_name, sort "Prop" Prop_name) with
            | Some level, _ ->
                Some
                  (Head_term
                     ( Sort (Universe (closed_level_term level)),
                       VSort (VUniverse (closed_level (level + 1))) ))
            | None, Some level ->
                Some
                  (Head_term
                     ( Sort (Proposition (closed_level_term level)),
                       VSort (VUniverse (closed_level (level + 1))) ))
            | None, None -> fail e atom.first ("not in scope: " ^ name)))
  | Parse.Ident -> (
      match find_entity e atom with
      | Some entity -> Some (head_of_entity e ctx atom.first entity)
      | None ->
          fail e atom.first ("not in scope: " ^ Parse.name_text e.tokens atom))
  | _ -> None

and head_of_tree e ctx (tree : Parse.expr Mixfix.tree) =
  match tree with
  | Mixfix.Leaf atom -> (
      match head_of_atom e ctx atom with
      | Some head -> (head, [])
      | None ->
          let term, type_ = infer e ctx atom in
          (Head_term (term, type_), []))
  | Mixfix.Apply (head, arguments) ->
      let head, earlier = head_of_tree e ctx head in
      (head, earlier @ List.map (argument_of e) arguments)
  | Mixfix.Operator (name, origin, arguments) ->
      ( head_of_name e ctx origin.first name,
        List.map
          (fun tree ->
            { arg_visibility = Explicit; arg_name = None; arg_tree = tree })
          arguments )

and constructor_type e ctx id =
  (* Parameters are not stored in constructor terms; fresh metas stand for
     them until the expected type or the arguments determine them. *)
  let info = constructor_of e id in
  let type_ = ref (Core.global e.core id).type_value in
  for _ = 1 to info.parameters do
    match Core.force e.core !type_ with
    | VPi (_, domain, closure) ->
        let meta = typed_meta e ctx (Core.origin e.core) domain in
        type_ := Core.instantiate e.core closure (eval e ctx meta)
    | _ -> raise (Internal "constructor parameter telescope")
  done;
  !type_

and infer_tree e ctx tree =
  let token = tree_token tree in
  let head, arguments = head_of_tree e ctx tree in
  match head with
  | Head_term (term, type_) -> apply_arguments e ctx token term type_ arguments
  | Head_constructors [ id ] ->
      apply_arguments e ctx token (Con id) (constructor_type e ctx id) arguments
  | Head_constructors _ ->
      fail e token "ambiguous constructor: its datatype cannot be inferred here"
  | Head_sort universe -> sort_application e ctx token universe arguments

and sort_application e ctx token universe arguments =
  match (universe, arguments) with
  | Set_name, [] ->
      (Sort (Universe (Def Core.level_zero)), VSort (VUniverse (closed_level 1)))
  | Prop_name, [] ->
      ( Sort (Proposition (Def Core.level_zero)),
        VSort (VUniverse (closed_level 1)) )
  | Omega_name, [] -> (Sort (Omega 0), VSort (VOmega 1))
  | (Set_name | Prop_name), [ { arg_visibility = Explicit; arg_tree; _ } ] ->
      let level = check_tree e ctx arg_tree (VDef (Core.level_type, [])) in
      let successor =
        VSort (VUniverse (Core.level_successor e.core (eval e ctx level)))
      in
      if universe = Set_name then (Sort (Universe level), successor)
      else (Sort (Proposition level), successor)
  | _ -> fail e token "a sort takes at most one explicit level argument"

and apply_arguments e ctx token term type_ arguments =
  match arguments with
  | [] -> (term, type_)
  | argument :: rest -> (
      let argument_token = tree_token argument.arg_tree in
      match Core.force e.core type_ with
      | VPi (binder, domain, closure) ->
          let matches =
            binder.visibility = argument.arg_visibility
            &&
            match argument.arg_name with
            | None -> true
            | Some name -> String.equal name binder.name
          in
          if matches && binder.irrelevant then (
            (* Check the argument, then erase it: irrelevant arguments are
               all equal, so one canonical value stands for each of them. *)
            e.erasing <- e.erasing + 1;
            ignore (check_tree e ctx argument.arg_tree domain);
            e.erasing <- e.erasing - 1;
            apply_arguments e ctx token
              (App (term, Def Core.erased))
              (Core.instantiate e.core closure (VDef (Core.erased, [])))
              rest)
          else if matches then
            let value = check_tree e ctx argument.arg_tree domain in
            apply_arguments e ctx token
              (App (term, value))
              (Core.instantiate e.core closure (eval e ctx value))
              rest
          else if binder.visibility = Implicit && binder.irrelevant then
            apply_arguments e ctx token
              (App (term, Def Core.erased))
              (Core.instantiate e.core closure (VDef (Core.erased, [])))
              arguments
          else if binder.visibility = Implicit then (
            Core.set_origin e.core token;
            let meta = typed_meta e ctx token domain in
            apply_arguments e ctx token
              (App (term, meta))
              (Core.instantiate e.core closure (eval e ctx meta))
              arguments)
          else if binder.visibility = Instance then
            unsupported e argument_token "instance argument resolution"
          else fail e argument_token "unexpected hidden argument"
      | VFlex _ when argument.arg_visibility = Explicit ->
          let domain = eval e ctx (fresh_meta e ctx) in
          let binder = Core.explicit "_" in
          let inner = bind e ctx "" binder domain in
          let codomain = fresh_meta e inner in
          unify e ctx argument_token type_
            (VPi (binder, domain, { env = ctx.env; body = codomain }));
          apply_arguments e ctx token term type_ arguments
      | other ->
          fail e argument_token
            (Printf.sprintf "%s is not a function type, but it is applied"
               (show e ctx other)))

and check_tree e ctx (tree : Parse.expr Mixfix.tree) expected =
  match tree with
  | Mixfix.Leaf atom
    when match atom.form with Parse.Ident -> false | _ -> true ->
      check e ctx atom expected
  | _ -> (
      match Core.force e.core expected with
      | VPi (binder, domain, closure) when binder.visibility <> Explicit ->
          let inner = bind e ctx "" binder domain in
          Lam
            ( binder,
              check_tree e inner tree
                (Core.instantiate e.core closure (VRigid (ctx.level, []))) )
      | expected -> (
          let token = tree_token tree in
          let head, arguments = head_of_tree e ctx tree in
          match head with
          | Head_constructors ids ->
              check_constructor e ctx token ids arguments expected
          | Head_term (term, type_) ->
              let term, type_ =
                apply_arguments e ctx token term type_ arguments
              in
              let term, type_ = insert_implicit e ctx term type_ in
              unify e ctx token type_ expected;
              term
          | Head_sort universe ->
              let term, type_ =
                sort_application e ctx token universe arguments
              in
              unify e ctx token type_ expected;
              term))

and check_constructor e ctx token ids arguments expected =
  let generic id =
    let term, type_ =
      apply_arguments e ctx token (Con id) (constructor_type e ctx id) arguments
    in
    let term, type_ = insert_implicit e ctx term type_ in
    unify e ctx token type_ expected;
    term
  in
  match Core.force e.core expected with
  | VDef (data, spine) when datatype_of e data <> None -> (
      match
        List.filter (fun id -> (constructor_of e id).datatype = data) ids
      with
      | [ id ] ->
          let info = constructor_of e id in
          let parameters = take info.parameters (arguments_of_spine spine) in
          let type_ =
            List.fold_left (instantiate_pi e) (Core.global e.core id).type_value
              parameters
          in
          let term, type_ =
            apply_arguments e ctx token (Con id) type_ arguments
          in
          let term, type_ = insert_implicit e ctx term type_ in
          unify e ctx token type_ expected;
          term
      | [] -> (
          match ids with
          | [ id ] -> generic id
          | _ ->
              fail e token
                ("no constructor of this name builds " ^ show e ctx expected))
      | _ -> fail e token "ambiguous constructor")
  | _ -> (
      match ids with
      | [ id ] -> generic id
      | _ ->
          fail e token
            "ambiguous constructor: the expected type is not yet known")

and check_record e ctx (expr : Parse.expr) fields expected =
  match Core.force e.core expected with
  | VDef (data, spine) -> (
      match datatype_of e data with
      | Some ({ record = true; _ } as info) ->
          let constructor = info.constructors.(0) in
          let parameters = take info.parameters (arguments_of_spine spine) in
          let type_ =
            ref
              (List.fold_left (instantiate_pi e)
                 (Core.global e.core constructor).type_value parameters)
          in
          let term = ref (Con constructor) in
          let remaining = ref fields in
          Array.iter
            (fun projection ->
              let name = Core.short_name (Core.global e.core projection).name in
              let value =
                match
                  List.partition
                    (fun (field, _) -> String.equal (text e field) name)
                    !remaining
                with
                | [ (_, value) ], rest ->
                    remaining := rest;
                    value
                | [], _ -> fail e expr.first ("missing record field: " ^ name)
                | (field, _) :: _, _ ->
                    fail e field ("duplicate record field: " ^ name)
              in
              match Core.force e.core !type_ with
              | VPi (_, domain, closure) ->
                  let checked = check e ctx value domain in
                  term := App (!term, checked);
                  type_ := Core.instantiate e.core closure (eval e ctx checked)
              | _ -> raise (Internal "record constructor arity"))
            info.projections;
          (match !remaining with
          | (field, _) :: _ ->
              fail e field ("not a field of this record: " ^ text e field)
          | [] -> ());
          !term
      | _ -> fail e expr.first (show e ctx expected ^ " is not a record type"))
  | other -> fail e expr.first (show e ctx other ^ " is not a record type")

(* Patterns. *)

let rec pattern_of e ctx (expr : Parse.expr) =
  match expr.form with
  | Parse.Paren inner -> pattern_of e ctx inner
  | Parse.Underscore -> P_wild
  | Parse.Absurd -> P_absurd expr.first
  | Parse.Dot inner -> P_dot inner
  | Parse.As (name, inner) -> P_as (text e name, name, pattern_of e ctx inner)
  | Parse.Ident -> (
      match find_entity e expr with
      | Some (Constructors ids) -> P_con (ids, [], expr.first)
      | _ ->
          if expr.first <> expr.last then
            fail e expr.first
              "a qualified name in a pattern must be a constructor"
          else P_var (text e expr.first, expr.first))
  | Parse.Raw_app atoms -> pattern_of_tree e ctx (resolve_operators e ctx atoms)
  | Parse.Literal -> (
      match (Lex.token e.tokens expr.first).#kind with
      | Lex.Decimal -> (
          let number = nat_literal e expr.first in
          match (builtin e "ZERO", builtin e "SUC") with
          | Some zero, Some suc when number <= 256 ->
              let rec build count =
                if count = 0 then P_con ([ zero ], [], expr.first)
                else
                  P_con
                    ( [ suc ],
                      [
                        {
                          visibility = Explicit;
                          argument = None;
                          pattern = build (count - 1);
                          origin = expr.first;
                        };
                      ],
                      expr.first )
              in
              build number
          | _ -> unsupported e expr.first "this literal pattern")
      | _ -> unsupported e expr.first "string and character literal patterns")
  | _ -> fail e expr.first "this is not a pattern"

and pattern_of_tree e ctx (tree : Parse.expr Mixfix.tree) =
  match tree with
  | Mixfix.Leaf atom -> pattern_of e ctx atom
  | Mixfix.Apply (Mixfix.Leaf ({ form = Parse.Ident; _ } as head), arguments)
    -> (
      match find_entity e head with
      | Some (Constructors ids) ->
          P_con (ids, List.map (argument_pattern e ctx) arguments, head.first)
      | _ ->
          fail e head.first
            "only a constructor can be applied to arguments in a pattern")
  | Mixfix.Apply (head, _) ->
      fail e (tree_token head) "this pattern is not a constructor application"
  | Mixfix.Operator (name, origin, arguments) -> (
      match Scope.find e.scope name with
      | Some { entity = Constructors ids; _ } ->
          P_con
            ( ids,
              List.map
                (fun argument ->
                  {
                    visibility = Explicit;
                    argument = None;
                    pattern = pattern_of_tree e ctx argument;
                    origin = tree_token argument;
                  })
                arguments,
              origin.first )
      | _ ->
          fail e origin.first
            ("the operator " ^ name ^ " is not a constructor in this pattern"))

and argument_pattern e ctx (tree : Parse.expr Mixfix.tree) =
  let hidden visibility (inner : Parse.expr) =
    match inner.form with
    | Parse.Named (name, value) ->
        {
          visibility;
          argument = Some (text e name);
          pattern = pattern_of e ctx value;
          origin = inner.first;
        }
    | _ ->
        {
          visibility;
          argument = None;
          pattern = pattern_of e ctx inner;
          origin = inner.first;
        }
  in
  match tree with
  | Mixfix.Leaf { form = Parse.Braces inner; _ } -> hidden Implicit inner
  | Mixfix.Leaf { form = Parse.Double_braces inner; _ } -> hidden Instance inner
  | _ ->
      {
        visibility = Explicit;
        argument = None;
        pattern = pattern_of_tree e ctx tree;
        origin = tree_token tree;
      }

type lhs =
  | Lhs_ellipsis
  | Lhs_name of string * int * Parse.expr Mixfix.tree list

let rec lhs_of_tree e ctx (tree : Parse.expr Mixfix.tree) =
  match tree with
  | Mixfix.Leaf { form = Parse.Ellipsis; _ } -> Lhs_ellipsis
  | Mixfix.Leaf ({ form = Parse.Ident; _ } as atom) when atom.first = atom.last
    ->
      Lhs_name (text e atom.first, atom.first, [])
  | Mixfix.Leaf { form = Parse.Underscore; first; _ } ->
      Lhs_name ("_", first, [])
  | Mixfix.Leaf { form = Parse.Paren inner; _ } ->
      lhs_of_tree e ctx (tree_of e ctx inner)
  | Mixfix.Apply (head, arguments) -> (
      match lhs_of_tree e ctx head with
      | Lhs_name (name, token, earlier) ->
          Lhs_name (name, token, earlier @ arguments)
      | Lhs_ellipsis ->
          fail e (tree_token tree) "an ellipsis cannot take further patterns")
  | Mixfix.Operator (name, origin, arguments) ->
      Lhs_name (name, origin.first, arguments)
  | Mixfix.Leaf atom -> fail e atom.first "expected a function clause"

let lhs e ctx (clause : Parse.clause) =
  lhs_of_tree e ctx (tree_of e ctx clause.lhs)

(* Group with-clauses under their parent, expanding ellipses. A clause with
   [k] with-expressions owns the following clauses that are ellipses or carry
   at least [k] more with-patterns than it does. *)
let rec build_nodes e ctx name (clauses : (int * Parse.clause * lhs) list)
    parent =
  match clauses with
  | [] -> []
  | (token, clause, lhs) :: rest ->
      let patterns, inherited =
        match (lhs, parent) with
        | Lhs_ellipsis, Some (parent : node) ->
            (parent.patterns, parent.with_patterns)
        | Lhs_ellipsis, None ->
            fail e token "an ellipsis needs a preceding with clause"
        | Lhs_name (found, head, arguments), _ ->
            if not (String.equal found name) then
              fail e head ("this clause does not define " ^ name);
            (List.map (argument_pattern e ctx) arguments, [])
      in
      let with_patterns =
        inherited @ List.map (pattern_of e ctx) clause.with_patterns
      in
      let node =
        {
          token;
          patterns;
          with_patterns;
          rewrites = clause.rewrites;
          withs = clause.withs;
          body = clause.rhs;
          where_ = clause.where_;
          children = [];
          used = false;
        }
      in
      if clause.withs = [] then node :: build_nodes e ctx name rest parent
      else
        let wanted = List.length with_patterns + List.length clause.withs in
        let rec split children = function
          | ((_, (child : Parse.clause), child_lhs) as entry) :: rest
            when child_lhs = Lhs_ellipsis
                 || List.length child.with_patterns >= wanted ->
              split (entry :: children) rest
          | rest -> (List.rev children, rest)
        in
        let children, rest = split [] rest in
        node.children <- build_nodes e ctx name children (Some node);
        node :: build_nodes e ctx name rest parent

let rec unused_node nodes =
  List.find_map
    (fun node ->
      if node.children <> [] then unused_node node.children
      else if node.used then None
      else Some node)
    nodes

(* Constructor field binders, read from the normalized constructor type. *)
let field_binders e constructor =
  let info = constructor_of e constructor in
  let rec skip count term =
    if count = 0 then term
    else
      match term with
      | Pi (_, _, body) -> skip (count - 1) body
      | _ -> raise (Internal "constructor parameter telescope")
  in
  let rec collect count term =
    if count = 0 then []
    else
      match term with
      | Pi (binder, _, body) -> binder :: collect (count - 1) body
      | _ -> raise (Internal "constructor field telescope")
  in
  collect info.fields
    (skip info.parameters (Core.global e.core constructor).type_)

let align e token (binders : binder list) (patterns : arg_pattern list) =
  let rec go (binders : binder list) (patterns : arg_pattern list) =
    match (binders, patterns) with
    | [], [] -> []
    | [], extra :: _ ->
        fail e extra.origin "too many arguments in a constructor pattern"
    | binder :: binders, pattern :: rest
      when binder.visibility = pattern.visibility
           &&
           match pattern.argument with
           | None -> true
           | Some name -> String.equal name binder.name ->
        pattern.pattern :: go binders rest
    | binder :: binders, _ when binder.visibility <> Explicit ->
        P_wild :: go binders patterns
    | _ :: _, [] -> fail e token "too few arguments in a constructor pattern"
    | _ :: _, pattern :: _ -> fail e pattern.origin "unexpected hidden pattern"
  in
  go binders patterns

let absorb row (pattern, slot) =
  let rec go row = function
    | P_var (name, token) ->
        { row with bindings = { name; slot; token } :: row.bindings }
    | P_wild -> row
    | P_dot expr -> { row with dots = (expr, slot) :: row.dots }
    | P_as (name, token, inner) ->
        go { row with bindings = { name; slot; token } :: row.bindings } inner
    | (P_con _ | P_absurd _) as pattern ->
        { row with active = row.active @ [ (pattern, slot) ] }
  in
  go row pattern

let canonical e ctx slot =
  match Core.force e.core (slot_value ctx slot) with
  | VCon (constructor, fields) -> Some (constructor, List.rev fields)
  | VLit (Nat number) -> (
      match (builtin e "ZERO", builtin e "SUC") with
      | Some zero, Some suc ->
          if number = 0 then Some (zero, [])
          else Some (suc, [ VLit (Nat (number - 1)) ])
      | _ -> None)
  | _ -> None

(* Decompose constructor patterns against slots whose value is already a
   constructor: bind each field to a defined slot and drop rows that name
   another constructor. Returns the terms of the new slots in creation order. *)
let rec normalize e (p : problem) bounds =
  let found =
    List.find_map
      (fun row ->
        List.find_map
          (fun (pattern, slot) ->
            match pattern with
            | P_con _ ->
                Option.map
                  (fun (constructor, fields) -> (slot, constructor, fields))
                  (canonical e p.ctx slot)
            | _ -> None)
          row.active)
      p.rows
  in
  match found with
  | None -> (p, List.rev bounds)
  | Some (slot, constructor, fields) ->
      let info = constructor_of e constructor in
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
            let here, others =
              List.partition (fun (_, other) -> other = slot) row.active
            in
            List.fold_left
              (fun row (pattern, _) ->
                match (row, pattern) with
                | None, _ -> None
                | Some row, P_con (ids, arguments, token) ->
                    if List.mem constructor ids then
                      Some
                        (List.fold_left absorb row
                           (List.combine
                              (align e token binders arguments)
                              slots))
                    else None
                | Some _, P_absurd _ -> None
                | Some row, _ -> Some row)
              (Some { row with active = others })
              here)
          p.rows
      in
      normalize e { p with ctx = !ctx; rows } !bounds

(* First-order unification of datatype indices over the flexible slots. *)
let rec unify_indices e ctx ~flexible equations =
  match equations with
  | [] -> Unified ctx
  | (left, right) :: rest -> (
      let left = Core.force e.core (refresh e ctx left) in
      let right = Core.force e.core (refresh e ctx right) in
      let solve slot value =
        if mentions e ctx slot value then
          match value with
          | VCon _ -> Impossible
          | _ ->
              Stuck
                (Printf.sprintf "%s occurs in %s"
                   (show e ctx (VRigid (slot, [])))
                   (show e ctx value))
        else unify_indices e (refine e ctx ~flexible slot value) ~flexible rest
      in
      let reflexive () =
        if e.without_k then
          Stuck
            (Printf.sprintf
               "cannot eliminate the reflexive equation %s = %s without K"
               (show e ctx left) (show e ctx right))
        else unify_indices e ctx ~flexible rest
      in
      match (left, right) with
      | VRigid (x, []), VRigid (y, []) when x = y -> reflexive ()
      | VRigid (x, []), VRigid (y, []) when x >= flexible && y >= flexible ->
          if x > y then solve x right else solve y left
      | VRigid (x, []), _ when x >= flexible -> solve x right
      | _, VRigid (y, []) when y >= flexible -> solve y left
      | VCon (left, left_fields), VCon (right, right_fields) ->
          if left <> right then Impossible
          else
            unify_indices e ctx ~flexible
              (List.combine left_fields right_fields @ rest)
      | VLit left, VLit right ->
          if left = right then unify_indices e ctx ~flexible rest
          else Impossible
      | VLit (Nat number), VCon (constructor, fields)
      | VCon (constructor, fields), VLit (Nat number) -> (
          match (builtin e "ZERO", builtin e "SUC", fields) with
          | Some zero, _, [] when constructor = zero ->
              if number = 0 then unify_indices e ctx ~flexible rest
              else Impossible
          | _, Some suc, [ field ] when constructor = suc ->
              if number = 0 then Impossible
              else
                unify_indices e ctx ~flexible
                  ((VLit (Nat (number - 1)), field) :: rest)
          | _ -> Impossible)
      | _ ->
          if Core.convertible e.core ctx.level left right then reflexive ()
          else
            Stuck
              (Printf.sprintf "%s ≟ %s" (show e ctx left) (show e ctx right)))

let name_slots e ctx (bindings : binding list) =
  let names = Array.of_list ctx.names in
  let binders = Array.of_list ctx.binders in
  List.iter
    (fun (binding : binding) ->
      if
        List.exists
          (fun (other : binding) ->
            other != binding && String.equal other.name binding.name)
          bindings
      then fail e binding.token ("repeated pattern variable: " ^ binding.name);
      let index = ctx.level - 1 - binding.slot in
      names.(index) <- binding.name;
      binders.(index) <- { (binders.(index)) with name = binding.name })
    bindings;
  { ctx with names = Array.to_list names; binders = Array.to_list binders }

let close ctx term =
  List.fold_left2
    (fun body binder type_ -> Pi (binder, Lazy.force type_, body))
    term ctx.binders ctx.telescope

(* Close over the context with every slot at or above [from] hidden. *)
let close_hidden ctx term =
  List.fold_left2
    (fun body (binder : binder) type_ ->
      Pi ({ binder with visibility = Implicit }, Lazy.force type_, body))
    term ctx.binders ctx.telescope

let generic_names level =
  List.init level (fun index -> "x" ^ string_of_int index)

let finish_declaration e mark =
  settle e;
  (match Core.retry e.core with
  | Some equation ->
      let names = generic_names equation.level in
      fail e equation.origin
        (Printf.sprintf "%s !=< %s"
           (Core.print e.core names
              (Core.quote e.core equation.level equation.left))
           (Core.print e.core names
              (Core.quote e.core equation.level equation.right)))
  | None -> ());
  for meta = mark to Core.meta_count e.core - 1 do
    if not (Core.meta_solved e.core meta) then
      fail e
        (Core.meta_origin e.core meta)
        "unsolved metavariable: this implicit argument cannot be inferred"
  done;
  if e.nesting = 0 then (
    e.obligations <- [];
    match Core.postponed e.core with
    | equation :: _ -> fail e equation.origin "unsolved constraint"
    | [] -> ())

let install e id tree =
  match (Core.global e.core id).definition with
  | Function fn -> fn.tree <- Some tree
  | _ -> raise (Internal "installing a tree on a non-function")

let add_function e ctx name type_ =
  let closed = close ctx type_ in
  let id =
    Core.add_global e.core ~name:(qualified e name) ~type_:closed
      ~type_value:(Core.eval e.core [] closed)
      (Function { tree = None; constant = None; builtin = None })
  in
  if e.root then e.session.definitions <- e.session.definitions + 1;
  id

let with_abstraction : (state -> problem -> ctx -> node -> tree) ref =
  ref (fun _ _ _ _ -> raise (Internal "with is not installed"))

let rewriting : (state -> problem -> ctx -> Parse.expr -> rhs -> tree) ref =
  ref (fun _ _ _ _ _ -> raise (Internal "rewrite is not installed"))

let where_block :
    (state -> ctx -> Parse.declaration list -> (ctx -> tree) -> tree) ref =
  ref (fun _ _ _ _ -> raise (Internal "where is not installed"))

let rec compile e (p : problem) =
  let p, bounds = normalize e p [] in
  List.fold_right
    (fun term tree -> Bound (term, tree))
    bounds (compile_normal e p)

and compile_normal e p =
  match p.rows with
  | [] -> (
      (* No clause is left. The case is still covered when a variable has an
         empty type, possibly an argument that was not introduced yet. *)
      let rec empty slot =
        if slot >= p.ctx.level then None
        else if
          List.nth p.ctx.bound (p.ctx.level - 1 - slot) && uninhabited e p slot
        then Some slot
        else empty (slot + 1)
      in
      match empty p.flexible with
      | Some slot -> (
          match Core.force e.core (slot_type p.ctx slot) with
          | VDef (data, _) ->
              let info = Option.get (datatype_of e data) in
              Split
                {
                  slot;
                  data;
                  branches = Array.make (Array.length info.constructors) None;
                }
          | _ -> raise (Internal "empty slot type"))
      | None -> (
          match Core.force e.core p.target with
          | VPi (binder, domain, closure) ->
              let slot = p.ctx.level in
              let ctx = bind e p.ctx "" binder domain in
              let target =
                Core.instantiate e.core closure (VRigid (slot, []))
              in
              let exposed =
                {
                  exposed_slot = slot;
                  exposed_visibility = binder.visibility;
                  exposed_name = binder.name;
                }
              in
              Bind
                (compile_normal e
                   { p with ctx; target; exposed = exposed :: p.exposed })
          | _ ->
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
  | row :: _ -> (
      match row.active with
      | (pattern, slot) :: _ -> (
          let token, absurd =
            match pattern with
            | P_con (_, _, token) -> (token, false)
            | P_absurd token -> (token, true)
            | _ -> (row.rhs.node.token, false)
          in
          match Core.force e.core (slot_value p.ctx slot) with
          | VRigid (variable, []) -> split e p row variable absurd token
          | other ->
              fail e token
                ("cannot match on " ^ show e p.ctx other
               ^ ": it is not a variable or a constructor"))
      | [] -> if row.rest <> [] then introduce e p row else finish e p row)

(* A variable whose datatype has no constructor consistent with its indices. *)
and uninhabited e p variable =
  match Core.force e.core (slot_type p.ctx variable) with
  | VDef (data, spine) -> (
      match datatype_of e data with
      | Some info when info.defined ->
          let arguments = arguments_of_spine spine in
          let parameters = take info.parameters arguments in
          let indices = drop info.parameters arguments in
          Array.for_all
            (fun constructor ->
              let type_ =
                ref
                  (List.fold_left (instantiate_pi e)
                     (Core.global e.core constructor).type_value parameters)
              in
              let ctx = ref p.ctx in
              for _ = 1 to (constructor_of e constructor).fields do
                match Core.force e.core !type_ with
                | VPi (binder, domain, closure) ->
                    let field = VRigid (!ctx.level, []) in
                    ctx := bind e !ctx "" binder domain;
                    type_ := Core.instantiate e.core closure field
                | _ -> raise (Internal "constructor field telescope")
              done;
              match Core.force e.core !type_ with
              | VDef (_, spine) -> (
                  let targets =
                    drop info.parameters (arguments_of_spine spine)
                  in
                  match
                    unify_indices e !ctx ~flexible:p.flexible
                      (List.combine indices targets)
                  with
                  | Impossible -> true
                  | Unified _ | Stuck _ -> false)
              | _ -> false)
            info.constructors
      | _ -> false)
  | _ -> false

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
              when pattern.visibility = binder.visibility
                   &&
                   match pattern.argument with
                   | None -> true
                   | Some name -> String.equal name binder.name ->
                absorb { row with rest } (pattern.pattern, slot)
            | _ when binder.visibility <> Explicit -> row
            | [] ->
                fail e row.rhs.node.token
                  "the clauses of one function need the same number of \
                   arguments"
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
  | other ->
      let token =
        match first.rest with
        | pattern :: _ -> pattern.origin
        | [] -> first.rhs.node.token
      in
      fail e token
        ("too many arguments: the remaining type is " ^ show e p.ctx other)

and split e p (row : row) variable absurd token =
  if variable < p.flexible then
    fail e token
      "cannot match on a variable that is bound outside this definition";
  if
    (List.nth p.ctx.binders (p.ctx.level - 1 - variable)).irrelevant
    && not absurd
  then fail e token "cannot match on an irrelevant argument";
  match Core.force e.core (slot_type p.ctx variable) with
  | VDef (data, spine) when datatype_of e data <> None ->
      let info = Option.get (datatype_of e data) in
      if not info.defined then
        fail e token "cannot match on a datatype before it is defined";
      let arguments = arguments_of_spine spine in
      let parameters = take info.parameters arguments in
      let indices = drop info.parameters arguments in
      let branches =
        Array.map
          (fun constructor ->
            let fields = (constructor_of e constructor).fields in
            let type_ =
              ref
                (List.fold_left (instantiate_pi e)
                   (Core.global e.core constructor).type_value parameters)
            in
            let ctx = ref p.ctx in
            let values = ref [] in
            for _ = 1 to fields do
              match Core.force e.core !type_ with
              | VPi (binder, domain, closure) ->
                  let field = VRigid (!ctx.level, []) in
                  ctx := bind e !ctx "" binder domain;
                  values := field :: !values;
                  type_ := Core.instantiate e.core closure field
              | _ -> raise (Internal "constructor field telescope")
            done;
            let targets =
              match Core.force e.core !type_ with
              | VDef (_, spine) ->
                  drop info.parameters (arguments_of_spine spine)
              | _ -> raise (Internal "constructor target")
            in
            match
              unify_indices e !ctx ~flexible:p.flexible
                (List.combine indices targets)
            with
            | Impossible -> None
            | Stuck reason ->
                fail e token
                  (Printf.sprintf
                     "cannot decide whether the constructor %s applies: %s"
                     (Core.short_name (Core.global e.core constructor).name)
                     reason)
            | Unified ctx ->
                if absurd then
                  fail e token
                    (Printf.sprintf
                       "this pattern is not absurd: the constructor %s applies"
                       (Core.short_name (Core.global e.core constructor).name));
                let value =
                  List.fold_left (Core.apply e.core)
                    (Core.eval e.core [] (Con constructor))
                    (List.rev !values)
                in
                let value = refresh e ctx value in
                let ctx = refine e ctx ~flexible:p.flexible variable value in
                let target = refresh e ctx p.target in
                Some (fields, compile e { p with ctx; target }))
          info.constructors
      in
      if absurd then row.rhs.node.used <- true;
      Split { slot = variable; data; branches }
  | other ->
      fail e token
        ("cannot match on a value of type " ^ show e p.ctx other
       ^ ": it is not a datatype")

and finish e p (row : row) =
  let ctx = name_slots e p.ctx row.bindings in
  List.iter
    (fun ((expr : Parse.expr), slot) ->
      match expr.form with
      | Parse.Underscore -> ()
      | _ -> (
          let term = check e ctx expr (slot_type ctx slot) in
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
  body e p ctx row.rhs

and body e p ctx (rhs : rhs) =
  match rhs.rewrites with
  | equation :: rest -> !rewriting e p ctx equation { rhs with rewrites = rest }
  | [] ->
      let node = rhs.node in
      if node.withs <> [] then (
        if node.where_ <> None then
          unsupported e node.token "a where block on a with clause";
        !with_abstraction e p ctx node)
      else (
        node.used <- true;
        match node.body with
        | None ->
            fail e node.token
              "this clause has no right-hand side and no absurd pattern"
        | Some expr -> (
            let leaf ctx = Body (check e ctx expr p.target) in
            match node.where_ with
            | None -> leaf ctx
            | Some declarations -> !where_block e ctx declarations leaf))

(* Declarations. *)

let visibility_of = function
  | Parse.Explicit -> Explicit
  | Parse.Implicit -> Implicit
  | Parse.Instance -> Instance

let binder_spelling e name =
  if (Lex.token e.tokens name).#kind = Lex.Underscore then "_" else text e name

(* Extend the context with a declaration telescope. Untyped binders get a
   metavariable type that the rest of the declaration must determine. *)
let bind_parameters e ctx (params : Parse.binding list) =
  List.fold_left
    (fun ctx (binding : Parse.binding) ->
      List.fold_left
        (fun ctx name ->
          Core.set_origin e.core name;
          let type_ =
            match binding.type_ with
            | Some type_ -> eval e ctx (fst (check_type e ctx type_))
            | None -> eval e ctx (fresh_meta e ctx)
          in
          let spelling = binder_spelling e name in
          bind e ctx
            (if spelling = "_" then "" else spelling)
            {
              name = spelling;
              visibility = visibility_of binding.visibility;
              irrelevant = binding.irrelevant;
            }
            type_)
        ctx binding.names)
    ctx params

(* Generalizable variables mentioned by a signature, in order of first use. *)
let rec generalized e ctx bound (expr : Parse.expr) found =
  match expr.form with
  | Parse.Ident when expr.first = expr.last -> (
      let name = text e expr.first in
      if List.mem name bound || local 0 name ctx.names >= 0 then found
      else
        match Scope.find e.scope name with
        | Some { entity = Generalizable index; _ }
          when not (List.mem index found) ->
            index :: found
        | _ -> found)
  | Parse.Raw_app atoms ->
      List.fold_left
        (fun found atom -> generalized e ctx bound atom found)
        found atoms
  | Parse.Paren inner
  | Parse.Braces inner
  | Parse.Double_braces inner
  | Parse.Dot inner
  | Parse.Named (_, inner) ->
      generalized e ctx bound inner found
  | Parse.Arrow (domain, codomain) ->
      generalized e ctx bound codomain (generalized e ctx bound domain found)
  | Parse.Lambda (bindings, body) | Parse.Pi (bindings, body) ->
      let bound, found =
        List.fold_left
          (fun (bound, found) (binding : Parse.binding) ->
            let found =
              match binding.type_ with
              | Some type_ -> generalized e ctx bound type_ found
              | None -> found
            in
            (List.map (text e) binding.names @ bound, found))
          (bound, found) bindings
      in
      generalized e ctx bound body found
  | _ -> found

let rec bind_generalized e ctx bound index =
  if List.mem_assoc index !bound then ctx
  else
    let variable = e.session.generalizables.(index) in
    let origin =
      {
        e with
        tokens = variable.variable_tokens;
        path = variable.variable_path;
        scope = variable.variable_scope;
      }
    in
    let dependencies =
      List.rev (generalized origin ctx [] variable.variable_type [])
    in
    let ctx =
      List.fold_left
        (fun ctx index -> bind_generalized e ctx bound index)
        ctx dependencies
    in
    let type_, _ = check_type origin ctx variable.variable_type in
    bound := (index, ()) :: !bound;
    bind e ctx variable.variable
      { name = variable.variable; visibility = Implicit; irrelevant = false }
      (eval e ctx type_)

(* Elaborate a signature in the section context and return its type over that
   context, with used generalizable variables bound as hidden arguments. *)
let signature e ctx (type_ : Parse.expr) =
  let variables = List.rev (generalized e ctx [] type_ []) in
  let bound = ref [] in
  let inner =
    List.fold_left
      (fun ctx index -> bind_generalized e ctx bound index)
      ctx variables
  in
  let term, sort = check_type e inner type_ in
  let rec wrap (inner : ctx) term =
    if inner.level = ctx.level then term
    else
      match (inner.binders, inner.telescope) with
      | binder :: binders, type_ :: telescope ->
          wrap
            { inner with level = inner.level - 1; binders; telescope }
            (Pi (binder, Lazy.force type_, term))
      | _ -> raise (Internal "generalized telescope")
  in
  (wrap inner term, sort, inner.level - ctx.level)

let function_of e name =
  if String.equal name "_" then
    Option.map fst
      (List.find_opt
         (fun (_, token) -> (Lex.token e.tokens token).#kind = Lex.Underscore)
         e.pending)
  else
    match Scope.find e.scope name with
    | Some { entity = Global (id, _); _ } when List.mem_assoc id e.pending ->
        Some id
    | _ -> None

let pragma_words e token =
  let text = text e token in
  if String.length text < 6 || not (String.ends_with ~suffix:"#-}" text) then
    fail e token "malformed pragma";
  String.sub text 3 (String.length text - 6)
  |> String.map (function '\n' | '\r' | '\t' -> ' ' | c -> c)
  |> String.split_on_char ' '
  |> List.filter (fun word -> word <> "")

let pragma e token =
  match pragma_words e token with
  | "OPTIONS" :: options ->
      List.iter
        (function
          | "--safe" -> e.safe <- true
          | "--without-K" | "--cubical-compatible" -> e.without_k <- true
          | "--with-K" -> e.without_k <- false
          | "--no-sized-types" | "--no-guardedness" | "--level-universe"
          | "--no-universe-polymorphism" | "--exact-split" | "--no-import-sorts"
          (* These enable features. Their constructs are separate errors
             until they are implemented, so the flag itself is harmless. *)
          | "--guardedness" | "--sized-types" | "--erasure" ->
              ()
          | option when String.starts_with ~prefix:"--warning=" option -> ()
          | option when String.starts_with ~prefix:"-W" option -> ()
          | option -> unsupported e token ("option " ^ option))
        options
  | [ "BUILTIN"; builtin; name ] -> (
      let core = e.core in
      let builtins = e.session.builtins in
      let function_ kind =
        match Scope.find e.scope name with
        | Some { entity = Global (id, _); _ } -> (
            match (Core.global core id).definition with
            | Function fn ->
                fn.builtin <- Some kind;
                Hashtbl.replace builtins builtin id
            | _ -> fail e token "this builtin must be a defined function")
        | _ -> fail e token ("not in scope: " ^ name)
      in
      let constructor () =
        match Scope.find e.scope name with
        | Some { entity = Constructors [ id ]; _ } -> id
        | _ -> fail e token ("expected a constructor: " ^ name)
      in
      let datatype () =
        match Scope.find e.scope name with
        | Some { entity = Global (id, _); _ } when datatype_of e id <> None ->
            (id, Option.get (datatype_of e id))
        | _ -> fail e token ("expected a datatype: " ^ name)
      in
      match builtin with
      | "NATURAL" -> (
          let id, info = datatype () in
          match info.constructors with
          | [| first; second |] ->
              let zero, suc =
                if (constructor_of e first).fields = 0 then (first, second)
                else (second, first)
              in
              if
                (constructor_of e zero).fields <> 0
                || (constructor_of e suc).fields <> 1
                || info.parameters <> 0 || info.indices <> 0
              then fail e token "NATURAL needs zero and successor constructors";
              Hashtbl.replace builtins "NATURAL" id;
              Hashtbl.replace builtins "ZERO" zero;
              Hashtbl.replace builtins "SUC" suc;
              Core.bind_naturals core ~zero ~suc
          | _ -> fail e token "NATURAL needs exactly two constructors")
      | "NATPLUS" -> function_ Nat_plus
      | "NATMINUS" -> function_ Nat_minus
      | "NATTIMES" -> function_ Nat_times
      | "NATEQUALS" -> function_ Nat_equal
      | "NATLESS" -> function_ Nat_less
      | "NATDIVSUCAUX" -> function_ Nat_div_helper
      | "NATMODSUCAUX" -> function_ Nat_mod_helper
      | "BOOL" | "LIST" | "MAYBE" | "UNIT" | "SIGMA" | "EQUALITY" ->
          let id, info = datatype () in
          Hashtbl.replace builtins builtin id;
          if builtin = "EQUALITY" then (
            if Array.length info.constructors <> 1 || info.indices <> 1 then
              fail e token "EQUALITY needs one constructor and one index";
            Hashtbl.replace builtins "REFL" info.constructors.(0))
      | "TRUE" ->
          let id = constructor () in
          Hashtbl.replace builtins builtin id;
          Core.bind_boolean core ~value:true id
      | "FALSE" ->
          let id = constructor () in
          Hashtbl.replace builtins builtin id;
          Core.bind_boolean core ~value:false id
      | _ -> unsupported e token ("builtin " ^ builtin))
  | ( "INLINE" | "NOINLINE" | "COMPILE" | "FOREIGN" | "DISPLAY" | "STATIC"
    | "WARNING_ON_USAGE" | "WARNING_ON_IMPORT" )
    :: _ ->
      ()
  | word :: _ -> unsupported e token ("pragma " ^ word)
  | [] -> fail e token "empty pragma"

let retag level scope =
  Scope.map scope (function
    | Global (id, prefix) -> Global (id, min prefix level)
    | other -> other)

let merge_scope e ~public (contents : entity Scope.t) =
  Scope.fold_names contents () (fun name (entry : entity Scope.entry) () ->
      let merged =
        match (entry.entity, Scope.find e.scope name) with
        | Constructors added, Some { entity = Constructors existing; _ } ->
            {
              entry with
              entity =
                Constructors
                  (added
                  @ List.filter (fun id -> not (List.mem id added)) existing);
            }
        | _ -> entry
      in
      e.scope <- Scope.add e.scope name merged;
      if public then e.exports <- Scope.add e.exports name entry);
  Scope.fold_modules contents () (fun name inner () ->
      e.scope <- Scope.add_module e.scope [ name ] inner;
      if public then e.exports <- Scope.add_module e.exports [ name ] inner)

let apply_directive e token (contents : entity Scope.t)
    (directive : Parse.directive) =
  let find (item : Parse.item) =
    let name = text e item.name in
    if item.module_ then (
      if Scope.find_module contents [ name ] = None then
        fail e item.name ("the module does not export the module " ^ name))
    else if Scope.find contents name = None then
      fail e item.name ("the module does not export " ^ name);
    name
  in
  let add result (item : Parse.item) target =
    let name = find item in
    if item.module_ then
      Scope.add_module result [ target ]
        (Option.get (Scope.find_module contents [ name ]))
    else Scope.add result target (Option.get (Scope.find contents name))
  in
  let renamed =
    List.map
      (fun (rename : Parse.rename) -> (find rename.from, rename))
      directive.renaming
  in
  let hidden = List.map find directive.hiding in
  ignore token;
  let base =
    match directive.using with
    | Some items ->
        List.fold_left
          (fun result (item : Parse.item) -> add result item (text e item.name))
          Scope.empty items
    | None ->
        let result =
          Scope.fold_names contents Scope.empty (fun name entry result ->
              if List.mem name hidden || List.mem_assoc name renamed then result
              else Scope.add result name entry)
        in
        Scope.fold_modules contents result (fun name inner result ->
            if List.mem name hidden then result
            else Scope.add_module result [ name ] inner)
  in
  List.fold_left
    (fun result (_, (rename : Parse.rename)) ->
      add result rename.from (text e rename.to_))
    base renamed

let trivial_directive (directive : Parse.directive) =
  directive.using = None && directive.hiding = [] && directive.renaming = []

let load_module : (state -> int -> string -> entity Scope.t) ref =
  ref (fun _ _ _ -> raise (Internal "module loading is not installed"))

let positivity : (state -> int array -> int -> unit) ref = ref (fun _ _ _ -> ())
let termination : (state -> (int * int) list -> unit) ref = ref (fun _ _ -> ())

let rec flatten_instances (declarations : Parse.declaration list) =
  List.concat_map
    (fun (declaration : Parse.declaration) ->
      match declaration.decl with
      | Parse.Block (Parse.Instance_block, inner) -> flatten_instances inner
      | _ -> [ declaration ])
    declarations

let rec collect_fixities e (declarations : Parse.declaration list) =
  List.iter
    (fun (declaration : Parse.declaration) ->
      match declaration.decl with
      | Parse.Fixity { associativity; level; names } ->
          let associativity =
            match associativity with
            | Parse.Left -> Mixfix.Left
            | Parse.Right -> Mixfix.Right
            | Parse.Non -> Mixfix.Non
          in
          List.iter
            (fun name ->
              e.fixities <-
                Names.add (text e name)
                  { Mixfix.associativity; level }
                  e.fixities)
            names
      | Parse.Block (_, inner) -> collect_fixities e inner
      | Parse.Record { body = Some body; _ } -> collect_fixities e body
      | _ -> ())
    declarations

let end_group e =
  if e.pending = [] && e.nesting = 0 && e.group <> [] then (
    let group = e.group in
    e.group <- [];
    !termination e group)

let rec declarations e ctx (list : Parse.declaration list) =
  let fixities = e.fixities in
  collect_fixities e list;
  let ctx = ref ctx in
  let step () =
    ctx := hide e.defined !ctx;
    e.defined <- []
  in
  let rec loop (list : Parse.declaration list) =
    match list with
    | [] -> ()
    | { decl = Parse.Clause _; _ } :: _ ->
        let rec run clauses = function
          | ({ decl = Parse.Clause clause; token } : Parse.declaration) :: rest
            ->
              run ((token, clause, lhs e !ctx clause) :: clauses) rest
          | rest -> (List.rev clauses, rest)
        in
        let clauses, rest = run [] list in
        define_clauses e !ctx clauses;
        step ();
        loop rest
    | declaration :: rest ->
        declare_one e !ctx declaration;
        step ();
        loop rest
  in
  loop list;
  e.fixities <- fixities;
  !ctx

and define_clauses e ctx clauses =
  match clauses with
  | [] -> ()
  | (token, (clause : Parse.clause), first) :: _ -> (
      match first with
      | Lhs_ellipsis -> fail e token "an ellipsis needs a preceding with clause"
      | Lhs_name (name, head, arguments) ->
          let rec own taken = function
            | ((_, _, Lhs_ellipsis) as entry) :: rest ->
                own (entry :: taken) rest
            | ((_, _, Lhs_name (other, _, _)) as entry) :: rest
              when String.equal other name ->
                own (entry :: taken) rest
            | rest -> (List.rev taken, rest)
          in
          let mine, rest = own [] clauses in
          (match function_of e name with
          | Some id ->
              define_function e ctx id head (build_nodes e ctx name mine None)
          | None ->
              if List.mem name e.declared then
                fail e head ("duplicate definition of " ^ name)
              else if
                arguments = []
                && List.length mine = 1
                && clause.withs = [] && clause.rewrites = []
                && clause.with_patterns = []
              then infer_definition e ctx name head clause
              else fail e head ("missing type signature for " ^ name));
          define_clauses e ctx rest)

and infer_definition e ctx name token (clause : Parse.clause) =
  match (clause.rhs, clause.where_) with
  | Some rhs, None ->
      let mark = Core.meta_count e.core in
      let term, type_ = infer e ctx rhs in
      finish_declaration e mark;
      let id = add_function e ctx name (quote e ctx type_) in
      let rec wrap count tree =
        if count = 0 then tree else wrap (count - 1) (Bind tree)
      in
      install e id (wrap ctx.level (Body term));
      declare e name (Global (id, ctx.level));
      e.group <- (id, token) :: e.group;
      end_group e
  | _ -> fail e token ("missing type signature for " ^ name)

and define_function e ctx id token nodes =
  let mark = Core.meta_count e.core in
  let global = Core.global e.core id in
  let target = ref global.type_value in
  for slot = 0 to ctx.level - 1 do
    target := instantiate_pi e !target (slot_value ctx slot)
  done;
  let rows =
    List.map
      (fun node ->
        {
          rhs = { node; rewrites = node.rewrites };
          active = [];
          bindings = [];
          dots = [];
          rest = node.patterns;
        })
      nodes
  in
  e.nesting <- e.nesting + 1;
  let tree =
    compile e
      {
        ctx;
        flexible = ctx.level;
        target = !target;
        rows;
        exposed = [];
        equations = [];
        owner = id;
        owner_token = token;
      }
  in
  e.nesting <- e.nesting - 1;
  (match unused_node nodes with
  | Some node ->
      fail e node.token "this clause is unreachable and was not checked"
  | None -> ());
  finish_declaration e mark;
  let rec wrap count tree =
    if count = 0 then tree else wrap (count - 1) (Bind tree)
  in
  install e id (wrap ctx.level tree);
  e.pending <- List.filter (fun (other, _) -> other <> id) e.pending;
  e.group <- (id, token) :: e.group;
  end_group e

and declare_signature e ctx ~postulate name (type_ : Parse.expr) =
  let mark = Core.meta_count e.core in
  let term, _, _ = signature e ctx type_ in
  finish_declaration e mark;
  let anonymous = (Lex.token e.tokens name).#kind = Lex.Underscore in
  let spelling = if anonymous then "_" else text e name in
  if (not anonymous) && List.mem spelling e.declared then
    fail e name ("duplicate definition of " ^ spelling);
  let id = add_function e ctx spelling term in
  if postulate then (Core.global e.core id).definition <- Axiom
  else e.pending <- (id, name) :: e.pending;
  (* [_ : T] followed by [_ = e] checks a term without naming it. *)
  if not anonymous then declare e spelling (Global (id, ctx.level))

and declare_one e ctx (declaration : Parse.declaration) =
  let token = declaration.token in
  match declaration.decl with
  | Parse.Clause _ -> raise (Internal "clauses are grouped by the caller")
  | Parse.Fixity _ -> ()
  | Parse.Pragma -> pragma e token
  | Parse.Signature { names; type_; irrelevant; visibility } ->
      if irrelevant then unsupported e token "irrelevant definitions";
      if visibility <> Parse.Explicit then
        fail e token "only record fields can be declared hidden";
      List.iter
        (fun name -> declare_signature e ctx ~postulate:false name type_)
        names
  | Parse.Block (kind, inner) -> (
      match kind with
      | Parse.Postulate ->
          if e.safe then fail e token "postulates are not allowed with --safe";
          List.iter
            (fun (inner : Parse.declaration) ->
              match inner.decl with
              | Parse.Signature { names; type_; _ } ->
                  List.iter
                    (fun name ->
                      declare_signature e ctx ~postulate:true name type_)
                    names
              | _ -> fail e inner.token "only type signatures can be postulated")
            inner
      | Parse.Variable ->
          List.iter
            (fun (inner : Parse.declaration) ->
              match inner.decl with
              | Parse.Signature { names; type_; _ } ->
                  List.iter (fun name -> declare_variable e name type_) names
              | _ ->
                  fail e inner.token
                    "only type signatures can declare generalizable variables")
            inner
      | Parse.Private ->
          let private_ = e.private_ in
          e.private_ <- true;
          ignore (declarations_in_block e ctx inner);
          e.private_ <- private_
      | Parse.Mutual -> mutual e ctx inner
      | Parse.Abstract | Parse.Opaque ->
          unsupported e token "abstract and opaque blocks"
      | Parse.Instance_block -> unsupported e token "instance declarations"
      | Parse.Field ->
          fail e token "a field block belongs in a record declaration")
  | Parse.Data { name; params; signature; constructors } ->
      data e ctx token name params signature constructors
  | Parse.Record { name; params; signature; body } ->
      record e ctx token name params signature body
  | Parse.Record_constructor _ | Parse.Record_directive _ ->
      fail e token "this directive belongs in a record declaration"
  | Parse.Module { name; params; body } -> module_ e ctx token name params body
  | Parse.Module_alias _ -> unsupported e token "module application"
  | Parse.Pattern_synonym _ -> unsupported e token "pattern synonyms"
  | Parse.Import { opened; name; arguments; alias; directive } ->
      if arguments <> [] then unsupported e token "import with module arguments";
      let module_name = Parse.name_text e.tokens name in
      let contents = !load_module e token module_name in
      let contents =
        if opened then contents else apply_directive e token contents directive
      in
      let path =
        match alias with
        | Some alias -> [ text e alias ]
        | None -> components e name
      in
      e.scope <- Scope.add_module e.scope path contents;
      if opened then
        merge_scope e ~public:directive.public
          (apply_directive e token contents directive)
  | Parse.Open { name; arguments; directive } -> (
      if arguments <> [] then unsupported e token "opening an applied module";
      match Scope.find_module e.scope (components e name) with
      | Some contents ->
          merge_scope e ~public:directive.public
            (apply_directive e token contents directive)
      | None ->
          fail e name.first
            ("no module " ^ Parse.name_text e.tokens name ^ " in scope"))

and declarations_in_block e ctx inner =
  (* Keyword blocks share the surrounding scope and pending signatures. *)
  let defined = e.defined in
  let ctx = declarations e ctx inner in
  e.defined <- e.defined @ defined;
  ctx

and declare_variable e name (type_ : Parse.expr) =
  let session = e.session in
  if session.generalizable_count = Array.length session.generalizables then (
    let capacity = max 16 (2 * session.generalizable_count) in
    let grown =
      Array.make capacity
        {
          variable = "";
          variable_tokens = e.tokens;
          variable_path = e.path;
          variable_scope = Scope.empty;
          variable_type = type_;
        }
    in
    Array.blit session.generalizables 0 grown 0 session.generalizable_count;
    session.generalizables <- grown);
  let index = session.generalizable_count in
  session.generalizables.(index) <-
    {
      variable = text e name;
      variable_tokens = e.tokens;
      variable_path = e.path;
      variable_scope = e.scope;
      variable_type = type_;
    };
  session.generalizable_count <- index + 1;
  declare e (text e name) (Generalizable index)

and mutual e ctx (inner : Parse.declaration list) =
  (* Declare every signature and datatype header first, then the bodies. *)
  List.iter
    (fun (declaration : Parse.declaration) ->
      match declaration.decl with
      | Parse.Data { name; params; signature = Some signature; _ } ->
          ignore (data_header e ctx declaration.token name params signature)
      | Parse.Record { name; params; signature = Some signature; _ } ->
          ignore
            (data_header e ctx declaration.token name params signature
               ~is_record:true)
      | _ -> ())
    inner;
  ignore (declarations_in_block e ctx inner)

and data_header ?(is_record = false) e ctx token name params
    (signature : Parse.expr) =
  let mark = Core.meta_count e.core in
  let inner = bind_parameters e ctx params in
  let term, _ = check_type e inner signature in
  (* Count the indices and find the sort the datatype lives in. *)
  let rec peel level count type_ =
    match Core.force e.core type_ with
    | VPi (_, _, closure) ->
        peel (level + 1) (count + 1)
          (Core.instantiate e.core closure (VRigid (level, [])))
    | VSort sort -> (count, level, sort)
    | other ->
        fail e signature.first
          (Core.print e.core (generic_names level)
             (Core.quote e.core level other)
          ^ " is not a sort")
  in
  let indices, level, sort = peel inner.level 0 (eval e inner term) in
  if is_record && indices <> 0 then
    fail e signature.first "a record type cannot have indices";
  let sort_term = Core.quote e.core level (VSort sort) in
  for index = 0 to indices - 1 do
    if Core.free_in index sort_term then
      fail e signature.first
        "the sort of a datatype cannot depend on its indices"
  done;
  finish_declaration e mark;
  let spelling = text e name in
  if List.mem spelling e.declared then
    fail e name ("duplicate definition of " ^ spelling);
  let closed = close inner term in
  let id =
    Core.add_global e.core ~name:(qualified e spelling) ~type_:closed
      ~type_value:(Core.eval e.core [] closed)
      (Datatype
         {
           parameters = inner.level;
           indices;
           constructors = [||];
           record = is_record;
           eta = false;
           projections = [||];
           positive = [||];
           defined = false;
         })
  in
  if e.root then e.session.definitions <- e.session.definitions + 1;
  declare e spelling (Global (id, ctx.level));
  ignore token;
  id

(* Reopen the parameter telescope of an already declared datatype, naming the
   parameters as the definition does. *)
and reopen_parameters e ctx id (params : Parse.binding list) token =
  let info = Option.get (datatype_of e id) in
  let names =
    List.concat_map
      (fun (binding : Parse.binding) ->
        List.map (fun name -> binder_spelling e name) binding.names)
      params
  in
  let type_ = ref (Core.global e.core id).type_value in
  for slot = 0 to ctx.level - 1 do
    type_ := instantiate_pi e !type_ (slot_value ctx slot)
  done;
  let inner = ref ctx in
  let names = ref names in
  for _ = ctx.level to info.parameters - 1 do
    match Core.force e.core !type_ with
    | VPi (binder, domain, closure) ->
        let name =
          match !names with
          | name :: rest ->
              names := rest;
              name
          | [] -> binder.name
        in
        let variable = VRigid (!inner.level, []) in
        inner :=
          bind e !inner
            (if name = "_" then "" else name)
            { binder with name } domain;
        type_ := Core.instantiate e.core closure variable
    | _ -> raise (Internal "datatype parameter telescope")
  done;
  if !names <> [] then fail e token "too many parameters in this definition";
  !inner

and data_sort e (inner : ctx) id =
  (* The datatype's sort, as a value over its parameters. *)
  let info = Option.get (datatype_of e id) in
  let type_ = ref (Core.global e.core id).type_value in
  for slot = 0 to inner.level - 1 do
    type_ := instantiate_pi e !type_ (slot_value inner slot)
  done;
  let level = ref inner.level in
  for _ = 1 to info.indices do
    type_ := instantiate_pi e !type_ (VRigid (!level, []));
    incr level
  done;
  match Core.force e.core !type_ with
  | VSort (VUniverse sort) ->
      let term = Core.quote e.core !level sort in
      let rec dummies count env =
        if count = 0 then env else dummies (count - 1) (Core.zero_level :: env)
      in
      VUniverse (Core.eval e.core (dummies info.indices inner.env) term)
  | VSort (VProposition sort) ->
      let term = Core.quote e.core !level sort in
      let rec dummies count env =
        if count = 0 then env else dummies (count - 1) (Core.zero_level :: env)
      in
      VProposition (Core.eval e.core (dummies info.indices inner.env) term)
  | VSort (VOmega omega) -> VOmega omega
  | _ -> raise (Internal "datatype sort")

and existing_datatype e name =
  match Scope.find e.scope (text e name) with
  | Some { entity = Global (id, _); _ } -> (
      match datatype_of e id with
      | Some info when not info.defined -> Some id
      | _ -> None)
  | _ -> None

and data e ctx token name params signature constructors =
  let id, inner =
    match (signature, existing_datatype e name) with
    | Some signature, None ->
        let id = data_header e ctx token name params signature in
        (id, reopen_parameters e ctx id params token)
    | Some _, Some id -> (id, reopen_parameters e ctx id params token)
    | None, Some id -> (id, reopen_parameters e ctx id params token)
    | None, None ->
        fail e name ("the datatype " ^ text e name ^ " has no signature")
  in
  match constructors with
  | None -> ()
  | Some constructors ->
      let info = Option.get (datatype_of e id) in
      let sort = data_sort e inner id in
      let ids = ref [] in
      let names = ref [] in
      let origins = ref [] in
      List.iter
        (fun (declaration : Parse.declaration) ->
          match declaration.decl with
          | Parse.Signature { names = constructor_names; type_; _ } ->
              List.iter
                (fun constructor_name ->
                  let mark = Core.meta_count e.core in
                  let term, constructor_sort = check_type e inner type_ in
                  finish_declaration e mark;
                  let value = eval e inner term in
                  let rec peel level fields type_ =
                    match Core.force e.core type_ with
                    | VPi (_, _, closure) ->
                        peel (level + 1) (fields + 1)
                          (Core.instantiate e.core closure (VRigid (level, [])))
                    | VDef (target, spine) when target = id ->
                        let arguments = arguments_of_spine spine in
                        List.iteri
                          (fun slot argument ->
                            if
                              slot < info.parameters
                              && not
                                   (Core.convertible e.core level argument
                                      (slot_value inner slot))
                            then
                              fail e type_position
                                "a constructor must target its datatype \
                                 applied to the declared parameters")
                          arguments;
                        fields
                    | other ->
                        fail e type_position
                          ("a constructor must build " ^ text e name ^ ", not "
                          ^ Core.print e.core (generic_names level)
                              (Core.quote e.core level other))
                  and type_position = type_.first in
                  let fields = peel inner.level 0 value in
                  if
                    not (Core.sort_leq e.core inner.level constructor_sort sort)
                  then
                    fail e type_.first
                      "this constructor does not fit in the universe of its \
                       datatype";
                  let spelling = text e constructor_name in
                  if List.mem spelling !names then
                    fail e constructor_name ("duplicate constructor " ^ spelling);
                  (match Scope.find e.scope spelling with
                  | Some { entity = Constructors _; _ } -> ()
                  | _ ->
                      if List.mem spelling e.declared then
                        fail e constructor_name
                          ("duplicate definition of " ^ spelling));
                  origins := type_.first :: !origins;
                  let closed = close_hidden inner (quote e inner value) in
                  let constructor =
                    Core.add_global e.core ~name:(qualified e spelling)
                      ~type_:closed
                      ~type_value:(Core.eval e.core [] closed)
                      (Constructor
                         {
                           datatype = id;
                           ordinal = List.length !ids;
                           parameters = inner.level;
                           fields;
                         })
                  in
                  if e.root then
                    e.session.definitions <- e.session.definitions + 1;
                  ids := constructor :: !ids;
                  names := spelling :: !names)
                constructor_names
          | _ ->
              fail e declaration.token
                "only constructor signatures can appear in a datatype")
        (flatten_instances constructors);
      let ids = List.rev !ids in
      let names = List.rev !names in
      info.constructors <- Array.of_list ids;
      !positivity e (Array.of_list (List.rev !origins)) id;
      info.defined <- true;
      let space =
        List.fold_left2
          (fun space name constructor ->
            Scope.add space name
              {
                Scope.entity = Constructors [ constructor ];
                fixity = pending_fixity e name;
              })
          Scope.empty names ids
      in
      List.iter2
        (fun name constructor -> declare e name (Constructors [ constructor ]))
        names ids;
      e.scope <- Scope.add_module e.scope [ text e name ] space;
      if not e.private_ then
        e.exports <- Scope.add_module e.exports [ text e name ] space

and record e ctx token name params signature body =
  let id, inner =
    match (signature, existing_datatype e name) with
    | Some signature, None ->
        let id =
          data_header e ctx token name params signature ~is_record:true
        in
        (id, reopen_parameters e ctx id params token)
    | _, Some id -> (id, reopen_parameters e ctx id params token)
    | None, None ->
        fail e name ("the record " ^ text e name ^ " has no signature")
  in
  match body with
  | None -> ()
  | Some body ->
      let info = Option.get (datatype_of e id) in
      let sort = data_sort e inner id in
      let constructor_name = ref None in
      let eta = ref None in
      let fields = ref [] in
      let fielded = ref inner in
      let total = ref sort in
      let sorts = ref [] in
      List.iter
        (fun (declaration : Parse.declaration) ->
          match declaration.decl with
          | Parse.Record_constructor constructor ->
              constructor_name := Some constructor
          | Parse.Record_directive directive -> (
              match text e directive with
              | "eta-equality" -> eta := Some true
              | "no-eta-equality" -> eta := Some false
              | "inductive" -> ()
              | "coinductive" -> unsupported e directive "coinductive records"
              | other -> unsupported e directive ("record directive " ^ other))
          | Parse.Block (Parse.Field, signatures) ->
              List.iter
                (fun (field : Parse.declaration) ->
                  match field.decl with
                  | Parse.Signature { names; type_; irrelevant; visibility } ->
                      List.iter
                        (fun field_name ->
                          let mark = Core.meta_count e.core in
                          let term, field_sort = check_type e !fielded type_ in
                          finish_declaration e mark;
                          let spelling = text e field_name in
                          let binder =
                            {
                              name = spelling;
                              visibility = visibility_of visibility;
                              irrelevant;
                            }
                          in
                          fields := (spelling, binder, term) :: !fields;
                          sorts := (field_sort, !fielded.level) :: !sorts;
                          fielded :=
                            bind e !fielded spelling binder
                              (eval e !fielded term))
                        names
                  | _ -> fail e field.token "expected a field signature")
                signatures
          | Parse.Fixity _ | Parse.Pragma -> ()
          | _ ->
              unsupported e declaration.token
                "declarations inside a record after its fields")
        (flatten_instances body);
      let fields = List.rev !fields in
      List.iter
        (fun (field_sort, level) ->
          (* A field's sort may not depend on earlier fields. *)
          let term = Core.quote e.core level (VSort field_sort) in
          for index = 0 to level - inner.level - 1 do
            if Core.free_in index term then
              fail e token "a field's universe cannot depend on earlier fields"
          done;
          let rec dummies count env =
            if count = 0 then env
            else dummies (count - 1) (Core.zero_level :: env)
          in
          let strengthened =
            match
              Core.eval e.core (dummies (level - inner.level) inner.env) term
            with
            | VSort strengthened -> strengthened
            | _ -> raise (Internal "field sort")
          in
          if not (Core.sort_leq e.core inner.level strengthened !total) then
            fail e token "a field does not fit in the universe of its record")
        !sorts;
      (* Constructor: fields → R params. *)
      let count = List.length fields in
      let target =
        let rec apply term slot =
          if slot = inner.level then term
          else
            apply (App (term, Var (inner.level + count - 1 - slot))) (slot + 1)
        in
        apply (Def id) 0
      in
      let constructor_type =
        List.fold_right
          (fun (_, binder, term) body -> Pi (binder, term, body))
          fields target
      in
      let closed = close_hidden inner constructor_type in
      let display =
        match !constructor_name with
        | Some constructor -> text e constructor
        | None -> text e name ^ ".constructor"
      in
      let constructor =
        Core.add_global e.core ~name:(qualified e display) ~type_:closed
          ~type_value:(Core.eval e.core [] closed)
          (Constructor
             {
               datatype = id;
               ordinal = 0;
               parameters = inner.level;
               fields = count;
             })
      in
      if e.root then e.session.definitions <- e.session.definitions + 1;
      info.constructors <- [| constructor |];
      (* Projections. *)
      let record_type =
        let rec apply value slot =
          if slot = inner.level then value
          else apply (Core.apply e.core value (slot_value inner slot)) (slot + 1)
        in
        apply (Core.eval e.core [] (Def id)) 0
      in
      let with_record = bind e inner "" (Core.explicit "r") record_type in
      let record_value = VRigid (inner.level, []) in
      let projections = Array.make count 0 in
      let values = ref [] in
      let space = ref Scope.empty in
      List.iteri
        (fun index (spelling, (binder : binder), term) ->
          let field_type = Core.eval e.core (!values @ inner.env) term in
          let field_term = quote e with_record field_type in
          let closed =
            close_hidden inner
              (Pi (Core.explicit "r", quote e inner record_type, field_term))
          in
          let projection =
            Core.add_global e.core
              ~name:(qualified e (text e name ^ "." ^ spelling))
              ~type_:closed
              ~type_value:(Core.eval e.core [] closed)
              (Function { tree = None; constant = None; builtin = None })
          in
          if e.root then e.session.definitions <- e.session.definitions + 1;
          projections.(index) <- projection;
          if binder.irrelevant then
            Hashtbl.replace e.session.irrelevant projection ();
          let rec wrap count tree =
            if count = 0 then tree else wrap (count - 1) (Bind tree)
          in
          install e projection
            (wrap (inner.level + 1) (Body (Proj (Var 0, index, projection))));
          values := Core.project e.core record_value index projection :: !values;
          space :=
            Scope.add !space spelling
              {
                Scope.entity = Global (projection, ctx.level);
                fixity = pending_fixity e spelling;
              })
        fields;
      info.projections <- projections;
      !positivity e [| token |] id;
      let recursive =
        List.exists (fun (_, _, term) -> mentions_global id term) fields
      in
      info.eta <- (match !eta with Some eta -> eta | None -> not recursive);
      info.defined <- true;
      (match !constructor_name with
      | Some named -> declare e (text e named) (Constructors [ constructor ])
      | None -> ());
      e.scope <- Scope.add_module e.scope [ text e name ] !space;
      if not e.private_ then
        e.exports <- Scope.add_module e.exports [ text e name ] !space

and mentions_global id = function
  | Def other | Con other -> other = id
  | Var _ | Meta _ | Lit _ -> false
  | Lam (_, body) -> mentions_global id body
  | Pi (_, domain, body) -> mentions_global id domain || mentions_global id body
  | App (fn, argument) -> mentions_global id fn || mentions_global id argument
  | Proj (record, _, _) -> mentions_global id record
  | Sort (Universe level | Proposition level) -> mentions_global id level
  | Sort (Omega _) -> false

and module_ e ctx token name params body =
  let mark = Core.meta_count e.core in
  let inner = bind_parameters e ctx params in
  finish_declaration e mark;
  let scope = e.scope in
  let exports = e.exports in
  let pending = e.pending in
  let qualifier = e.qualifier in
  let defined = e.defined in
  let declared = e.declared in
  let private_ = e.private_ in
  e.exports <- Scope.empty;
  e.pending <- [];
  e.declared <- [];
  e.private_ <- false;
  (match name with
  | Some (name : Parse.expr) ->
      e.qualifier <- qualified e (Parse.name_text e.tokens name)
  | None -> ());
  ignore (declarations e inner body);
  (match e.pending with
  | (_, missing) :: _ ->
      fail e missing ("missing definition of " ^ text e missing)
  | [] -> ());
  let contents = retag ctx.level e.exports in
  e.scope <- scope;
  e.exports <- exports;
  e.pending <- pending;
  e.qualifier <- qualifier;
  e.defined <- defined;
  e.declared <- declared;
  e.private_ <- private_;
  ignore token;
  match name with
  | Some name ->
      let path = components e name in
      e.scope <- Scope.add_module e.scope path contents;
      if not e.private_ then
        e.exports <- Scope.add_module e.exports path contents
  | None -> merge_scope e ~public:(not e.private_) contents

(* Local definitions are lifted over the whole context and stay private. *)
let local_block e ctx (list : Parse.declaration list) continue =
  let scope = e.scope in
  let exports = e.exports in
  let pending = e.pending in
  let defined = e.defined in
  let declared = e.declared in
  let private_ = e.private_ in
  e.pending <- [];
  e.defined <- [];
  e.declared <- [];
  e.private_ <- true;
  e.nesting <- e.nesting + 1;
  let inner = declarations e ctx list in
  (match e.pending with
  | (_, missing) :: _ ->
      fail e missing ("missing definition of " ^ text e missing)
  | [] -> ());
  let result = continue inner in
  e.nesting <- e.nesting - 1;
  e.scope <- scope;
  e.exports <- exports;
  e.pending <- pending;
  e.defined <- defined;
  e.declared <- declared;
  e.private_ <- private_;
  result

let () =
  local_declarations := local_block;
  where_block := local_block

(* A pattern-matching lambda is an auxiliary function over the context. *)
let () =
  extended_lambda :=
    fun e ctx (expr : Parse.expr) expected ->
      e.auxiliaries <- e.auxiliaries + 1;
      let name = Printf.sprintf "λ-%d" e.auxiliaries in
      let id = add_function e ctx name (quote e ctx expected) in
      let node patterns body =
        {
          token = expr.first;
          patterns;
          with_patterns = [];
          rewrites = [];
          withs = [];
          body;
          where_ = None;
          children = [];
          used = false;
        }
      in
      let nodes =
        match expr.form with
        | Parse.Absurd_lambda visibility ->
            [
              node
                [
                  {
                    visibility = visibility_of visibility;
                    argument = None;
                    pattern = P_absurd expr.first;
                    origin = expr.first;
                  };
                ]
                None;
            ]
        | Parse.Ext_lambda clauses ->
            List.map
              (fun (clause : Parse.lam_clause) ->
                node
                  (List.map
                     (fun atom -> argument_pattern e ctx (Mixfix.Leaf atom))
                     clause.patterns)
                  clause.body)
              clauses
        | _ -> raise (Internal "not a pattern-matching lambda")
      in
      define_function e ctx id expr.first nodes;
      fst (global_reference e ctx id ctx.level)

(* Modules and files. *)

let primitive_names =
  let add scope name entity =
    Scope.add scope name { Scope.entity; fixity = Mixfix.default_fixity }
  in
  let scope = add Scope.empty "Set" (Sort_name Set_name) in
  let scope = add scope "Prop" (Sort_name Prop_name) in
  add scope "Setω" (Sort_name Omega_name)

let primitive_module =
  let add scope name entity fixity =
    Scope.add scope name { Scope.entity; fixity }
  in
  let scope =
    add primitive_names "Level"
      (Global (Core.level_type, 0))
      Mixfix.default_fixity
  in
  let scope =
    add scope "lzero" (Global (Core.level_zero, 0)) Mixfix.default_fixity
  in
  let scope =
    add scope "lsuc" (Global (Core.level_suc, 0)) Mixfix.default_fixity
  in
  add scope "_⊔_"
    (Global (Core.level_max, 0))
    { Mixfix.associativity = Mixfix.Left; level = 6.0 }

let session ?max_steps ?max_depth ?solve ~load () =
  {
    core = Core.create ?max_steps ?max_depth ();
    load;
    modules = Hashtbl.create 64;
    builtins = Hashtbl.create 64;
    generalizables = [||];
    generalizable_count = 0;
    definitions = 0;
    irrelevant = Hashtbl.create 16;
    solve;
  }

(* Definitions of the checked file itself, without its imports. *)
let definitions session = session.definitions

(* Goals, as seen by a proof search. *)
let goal_names goal = goal.goal_ctx.names

let goal_visibility goal =
  match Core.force goal.goal_core goal.goal_type with
  | VPi (binder, _, _) -> Some binder.visibility
  | _ -> None

let goal_accepts goal index =
  index >= 0
  && index < goal.goal_ctx.level
  && Core.convertible goal.goal_core goal.goal_ctx.level
       (List.nth goal.goal_ctx.types index)
       goal.goal_type

let goal_enter goal name =
  match Core.force goal.goal_core goal.goal_type with
  | VPi (binder, domain, closure) ->
      let ctx = goal.goal_ctx in
      {
        goal with
        goal_ctx =
          {
            level = ctx.level + 1;
            env = VRigid (ctx.level, []) :: ctx.env;
            types = domain :: ctx.types;
            names = name :: ctx.names;
            binders = { binder with name } :: ctx.binders;
            telescope =
              lazy (Core.quote goal.goal_core ctx.level domain) :: ctx.telescope;
            bound = true :: ctx.bound;
          };
        goal_type =
          Core.instantiate goal.goal_core closure (VRigid (ctx.level, []));
      }
  | _ -> invalid_arg "Elab.goal_enter: the goal is not a function type"

let core (session : session) = session.core

let check_source session ~root ~path ~name tokens (file : Parse.t) =
  let e =
    {
      session;
      core = session.core;
      path;
      tokens;
      scope = primitive_names;
      exports = Scope.empty;
      fixities = Names.empty;
      pending = [];
      group = [];
      defined = [];
      declared = [];
      private_ = false;
      safe = false;
      without_k = false;
      qualifier = name;
      nesting = 0;
      auxiliaries = 0;
      obligations = [];
      erasing = 0;
      root;
    }
  in
  ignore (declarations e empty_ctx (Parse.preamble file));
  e.declared <- [];
  let ctx =
    match Parse.header file with
    | Some (_, params) ->
        let mark = Core.meta_count e.core in
        let ctx = bind_parameters e empty_ctx params in
        finish_declaration e mark;
        ctx
    | None -> empty_ctx
  in
  ignore (declarations e ctx (Parse.declarations file));
  (match e.pending with
  | (_, missing) :: _ ->
      fail e missing ("missing definition of " ^ text e missing)
  | [] -> ());
  retag 0 e.exports

let source_error path tokens token message =
  let position = Lex.token tokens token in
  Error
    {
      path;
      start = position.#start;
      length = position.#length;
      line = position.#line;
      column = position.#column;
      message;
    }

let () =
  load_module :=
    fun e token name ->
      let session = e.session in
      match Hashtbl.find_opt session.modules name with
      | Some (Checked scope) -> scope
      | Some Checking ->
          fail e token ("cyclic module dependency through " ^ name)
      | None -> (
          if String.equal name "Agda.Primitive" then primitive_module
          else
            match session.load name with
            | None -> fail e token ("module not found: " ^ name)
            | Some (path, text) ->
                Hashtbl.replace session.modules name Checking;
                let tokens = Lex.scan (Source.of_string text) in
                if Lex.has_errors tokens then
                  raise
                    (source_error path tokens 0 "source contains lexical errors");
                let file =
                  try Parse.parse tokens
                  with Parse.Error { token; message } ->
                    raise (source_error path tokens token message)
                in
                let scope =
                  check_source session ~root:false ~path ~name tokens file
                in
                Hashtbl.replace session.modules name (Checked scope);
                scope)

let check session ~path (file : Parse.t) =
  let tokens = Parse.tokens file in
  let name =
    match Parse.header file with
    | Some (name, _) -> Parse.name_text tokens name
    | None -> Filename.remove_extension (Filename.basename path)
  in
  Hashtbl.replace session.modules name Checking;
  let scope = check_source session ~root:true ~path ~name tokens file in
  Hashtbl.replace session.modules name (Checked scope)

(* A checker for elaborated core terms. With-abstraction rewrites types
   syntactically, so its result is checked again before it is trusted. *)

exception Ill_typed of string

let rec core_infer e ctx term =
  match term with
  | Var index ->
      if index < 0 || index >= ctx.level then
        raise (Ill_typed "unbound variable");
      List.nth ctx.types index
  | Def id -> (Core.global e.core id).type_value
  | App _ -> (
      let head, arguments = Core.spine_view [] term in
      match head with
      | Con _ -> raise (Ill_typed "a constructor needs an expected type")
      | _ ->
          List.fold_left
            (fun type_ argument ->
              match Core.force e.core type_ with
              | VPi (_, domain, closure) ->
                  core_check e ctx argument domain;
                  Core.instantiate e.core closure (eval e ctx argument)
              | other ->
                  raise
                    (Ill_typed
                       (show e ctx other
                      ^ " is applied but is not a function type")))
            (core_infer e ctx head) arguments)
  | Pi (binder, domain, codomain) ->
      let domain_sort = core_sort e ctx domain in
      let inner = bind e ctx "" binder (eval e ctx domain) in
      let codomain_sort = core_sort e inner codomain in
      VSort (Core.pi_sort e.core ctx.level domain_sort codomain_sort)
  | Sort (Universe level | Proposition level) ->
      core_check e ctx level (VDef (Core.level_type, []));
      VSort (VUniverse (Core.level_successor e.core (eval e ctx level)))
  | Sort (Omega level) -> VSort (VOmega (level + 1))
  | Lit (Nat _) -> (
      match builtin e "NATURAL" with
      | Some nat -> VDef (nat, [])
      | None ->
          raise (Ill_typed "a natural literal without the NATURAL builtin"))
  | Proj (record, field, projection) -> (
      let record_type = core_infer e ctx record in
      match
        spine_type e record_type (eval e ctx record)
          [ EProj (field, projection) ]
      with
      | Some type_ -> type_
      | None ->
          raise (Ill_typed "a projection from a value that is not a record"))
  | Meta _ -> raise (Ill_typed "an unsolved metavariable")
  | Lam _ | Con _ | Lit _ ->
      raise (Ill_typed "this term needs an expected type")

and core_sort e ctx term =
  match Core.force e.core (core_infer e ctx term) with
  | VSort sort -> sort
  | other -> raise (Ill_typed (show e ctx other ^ " is not a sort"))

and core_check e ctx term expected =
  let expected = Core.force e.core expected in
  match (term, expected) with
  | Lam (_, body), VPi (binder, domain, closure) ->
      core_check e
        (bind e ctx "" binder domain)
        body
        (Core.instantiate e.core closure (VRigid (ctx.level, [])))
  | _ -> (
      let head, arguments = Core.spine_view [] term in
      let agree inferred =
        try Core.equate e.core ctx.level inferred expected
        with Mismatch ->
          raise
            (Ill_typed
               (Printf.sprintf "%s !=< %s" (show e ctx inferred)
                  (show e ctx expected)))
      in
      match (head, expected) with
      | Con constructor, VDef (data, spine)
        when (constructor_of e constructor).datatype = data ->
          let info = constructor_of e constructor in
          let parameters = take info.parameters (arguments_of_spine spine) in
          let type_ =
            List.fold_left (instantiate_pi e)
              (Core.global e.core constructor).type_value parameters
          in
          agree
            (List.fold_left
               (fun type_ argument ->
                 match Core.force e.core type_ with
                 | VPi (_, domain, closure) ->
                     core_check e ctx argument domain;
                     Core.instantiate e.core closure (eval e ctx argument)
                 | _ -> raise (Ill_typed "too many constructor arguments"))
               type_ arguments)
      | Con _, _ ->
          raise
            (Ill_typed
               (show_term e ctx term ^ " does not have the type "
              ^ show e ctx expected))
      | Meta _, _ -> ()
      | Def id, _ when id = Core.erased -> ()
      | _ -> agree (core_infer e ctx term))

let () =
  verify_candidate :=
    fun e ctx term expected ->
      let depth = Core.depth e.core in
      try
        core_check e ctx term expected;
        true
      with Ill_typed _ | Internal _ ->
        Core.restore_depth e.core depth;
        false

(* With-abstraction. *)

let truncate ctx level =
  let count = ctx.level - level in
  {
    level;
    env = drop count ctx.env;
    types = drop count ctx.types;
    names = drop count ctx.names;
    binders = drop count ctx.binders;
    telescope = drop count ctx.telescope;
    bound = drop count ctx.bound;
  }

let free_levels size term =
  let found = ref [] in
  let rec go depth = function
    | Var index ->
        if index >= depth then
          let level = size - 1 - (index - depth) in
          if not (List.mem level !found) then found := level :: !found
    | Def _ | Con _ | Meta _ | Lit _ | Sort (Omega _) -> ()
    | Lam (_, body) -> go (depth + 1) body
    | Pi (_, domain, body) ->
        go depth domain;
        go (depth + 1) body
    | App (fn, argument) ->
        go depth fn;
        go depth argument
    | Proj (record, _, _) -> go depth record
    | Sort (Universe level | Proposition level) -> go depth level
  in
  go 0 term;
  !found

(* Is [term], found under [depth] more binders, the same as [needle]?
   Placeholders are negative indices and are never shifted. *)
let rec same_shifted depth inner term needle =
  match (term, needle) with
  | Var left, Var right ->
      if right < 0 || right < inner then left = right else left = right + depth
  | Def left, Def right | Con left, Con right | Meta left, Meta right ->
      left = right
  | Lit left, Lit right -> left = right
  | Lam (_, left), Lam (_, right) -> same_shifted depth (inner + 1) left right
  | Pi (left_binder, left_domain, left), Pi (right_binder, right_domain, right)
    ->
      left_binder.visibility = right_binder.visibility
      && same_shifted depth inner left_domain right_domain
      && same_shifted depth (inner + 1) left right
  | App (left_fn, left), App (right_fn, right) ->
      same_shifted depth inner left_fn right_fn
      && same_shifted depth inner left right
  | Proj (left, left_field, _), Proj (right, right_field, _) ->
      left_field = right_field && same_shifted depth inner left right
  | Sort (Universe left), Sort (Universe right)
  | Sort (Proposition left), Sort (Proposition right) ->
      same_shifted depth inner left right
  | Sort (Omega left), Sort (Omega right) -> left = right
  | _ -> false

let rec replace needle placeholder depth term =
  if same_shifted depth 0 term needle then placeholder
  else
    match term with
    | Var _ | Def _ | Con _ | Meta _ | Lit _ | Sort (Omega _) -> term
    | Lam (binder, body) ->
        Lam (binder, replace needle placeholder (depth + 1) body)
    | Pi (binder, domain, body) ->
        Pi
          ( binder,
            replace needle placeholder depth domain,
            replace needle placeholder (depth + 1) body )
    | App (fn, argument) ->
        App
          ( replace needle placeholder depth fn,
            replace needle placeholder depth argument )
    | Proj (record, field, projection) ->
        Proj (replace needle placeholder depth record, field, projection)
    | Sort (Universe level) ->
        Sort (Universe (replace needle placeholder depth level))
    | Sort (Proposition level) ->
        Sort (Proposition (replace needle placeholder depth level))

(* Move a term over the parent context (with placeholders) to a position at
   level [base] of the auxiliary telescope. *)
let relevel ~size ~base ~of_level ~of_placeholder term =
  let rec go depth = function
    | Var index ->
        if index < 0 then Var (base + depth - of_placeholder (-1 - index) - 1)
        else if index < depth then Var index
        else
          let target = of_level (size - 1 - (index - depth)) in
          if target < 0 || target >= base then raise Exit;
          Var (base + depth - target - 1)
    | (Def _ | Con _ | Meta _ | Lit _ | Sort (Omega _)) as term -> term
    | Lam (binder, body) -> Lam (binder, go (depth + 1) body)
    | Pi (binder, domain, body) ->
        Pi (binder, go depth domain, go (depth + 1) body)
    | App (fn, argument) -> App (go depth fn, go depth argument)
    | Proj (record, field, projection) ->
        Proj (go depth record, field, projection)
    | Sort (Universe level) -> Sort (Universe (go depth level))
    | Sort (Proposition level) -> Sort (Proposition (go depth level))
  in
  go 0 term

type equation =
  | Plain
  | Bound_equation of int * term
  | Rewrite_equation of term * term * term

type item = {
  item_term : term;
  item_value : value;
  item_type : value;
  item_equation : equation;
}

let equality_type e token =
  match builtin e "EQUALITY" with
  | Some equality -> equality
  | None ->
      fail e token
        "this needs the EQUALITY builtin (import Agda.Builtin.Equality)"

(* Abstract the items out of the goal and of the types of the clause's own
   variables, and move the rest of the clause into an auxiliary function
   [aux Δ₁ w… Δ₂]. [rows] builds that function's clauses from the map of
   parent slots to auxiliary slots and the slots of the abstracted values. *)
let abstract e (p : problem) ctx token (items : item list) rows =
  let core = e.core in
  let size = ctx.level in
  let prefix = p.flexible in
  let count = List.length items in
  let items = Array.of_list items in
  let quote_here value = Core.quote core size value in
  let own = List.init (size - prefix) (fun offset -> prefix + offset) in
  let is_bound level = List.nth ctx.bound (size - 1 - level) in
  let bound = List.filter is_bound own in
  let types = Array.make size (Var 0) in
  List.iter
    (fun level -> types.(level) <- quote_here (slot_type ctx level))
    bound;
  let target = ref (quote_here p.target) in
  let needles = Array.map (fun item -> quote_here item.item_value) items in
  let item_types = Array.map (fun item -> quote_here item.item_type) items in
  let equality = lazy (equality_type e token) in
  let equation_terms =
    Array.map
      (fun item ->
        match item.item_equation with
        | Plain -> [||]
        | Bound_equation (_, level) -> [| level |]
        | Rewrite_equation (_, level, right) -> [| level; right |])
      items
  in
  (* The variables the abstracted values depend on come first. *)
  let dependencies level =
    List.filter
      (fun other -> List.mem other bound)
      (free_levels size types.(level))
  in
  let needed = ref [] in
  let rec need level =
    if List.mem level bound && not (List.mem level !needed) then (
      needed := level :: !needed;
      List.iter need (dependencies level))
  in
  Array.iteri
    (fun index _ ->
      List.iter need (free_levels size needles.(index));
      List.iter need (free_levels size item_types.(index));
      Array.iter
        (fun term -> List.iter need (free_levels size term))
        equation_terms.(index))
    items;
  let sort members =
    let visited = ref [] in
    let result = ref [] in
    let rec visit level =
      if not (List.mem level !visited) then (
        visited := level :: !visited;
        List.iter
          (fun other -> if List.mem other members then visit other)
          (dependencies level);
        result := level :: !result)
    in
    List.iter visit members;
    List.rev !result
  in
  let first = sort (List.filter (fun level -> List.mem level !needed) bound) in
  let second =
    sort (List.filter (fun level -> not (List.mem level !needed)) bound)
  in
  (* Replace each value by its placeholder in everything bound after it. *)
  let equation_types = Array.make count None in
  for index = 0 to count - 1 do
    let needle = needles.(index) in
    let placeholder = Var (-1 - index) in
    let substitute term = replace needle placeholder 0 term in
    (match items.(index).item_equation with
    | Plain -> ()
    | Bound_equation _ ->
        let level = equation_terms.(index).(0) in
        equation_types.(index) <-
          Some
            (App
               ( App
                   ( App
                       ( App (Def (Lazy.force equality), level),
                         item_types.(index) ),
                     needle ),
                 placeholder ))
    | Rewrite_equation _ ->
        let level = equation_terms.(index).(0) in
        let right = substitute equation_terms.(index).(1) in
        equation_types.(index) <-
          Some
            (App
               ( App
                   ( App
                       ( App (Def (Lazy.force equality), level),
                         item_types.(index) ),
                     placeholder ),
                 right )));
    for later = index + 1 to count - 1 do
      needles.(later) <- substitute needles.(later);
      item_types.(later) <- substitute item_types.(later);
      equation_terms.(later) <- Array.map substitute equation_terms.(later)
    done;
    List.iter (fun level -> types.(level) <- substitute types.(level)) second;
    target := substitute !target
  done;
  (* Positions in the auxiliary telescope. *)
  let of_parent = Array.make size (-1) in
  for level = 0 to prefix - 1 do
    of_parent.(level) <- level
  done;
  let next = ref prefix in
  let assign level =
    of_parent.(level) <- !next;
    incr next
  in
  List.iter assign first;
  let value_slots = Array.make count 0 in
  let equation_slots = Array.make count (-1) in
  for index = 0 to count - 1 do
    value_slots.(index) <- !next;
    incr next;
    if equation_types.(index) <> None then (
      equation_slots.(index) <- !next;
      incr next)
  done;
  List.iter assign second;
  let total = !next in
  let move base term =
    try
      relevel ~size ~base
        ~of_level:(fun level -> of_parent.(level))
        ~of_placeholder:(fun index -> value_slots.(index))
        term
    with Exit ->
      fail e token
        "cannot abstract here: a variable's type depends on the abstracted \
         value in a way that cannot be reordered"
  in
  let binder_of level = List.nth ctx.binders (size - 1 - level) in
  let entries =
    List.map
      (fun level ->
        ( of_parent.(level),
          { (binder_of level) with visibility = Explicit },
          types.(level) ))
      first
    @ List.concat
        (List.init count (fun index ->
             (value_slots.(index), Core.explicit "w", item_types.(index))
             ::
             (match equation_types.(index) with
             | Some type_ ->
                 [ (equation_slots.(index), Core.explicit "eq", type_) ]
             | None -> [])))
    @ List.map
        (fun level ->
          ( of_parent.(level),
            { (binder_of level) with visibility = Explicit },
            types.(level) ))
        second
  in
  let auxiliary_type =
    List.fold_right
      (fun (slot, binder, type_) body -> Pi (binder, move slot type_, body))
      entries (move total !target)
  in
  let outer = truncate ctx prefix in
  (try ignore (core_sort e outer auxiliary_type)
   with Ill_typed reason ->
     fail e token
       ("the type of the generated with-function is not well-formed: " ^ reason));
  e.auxiliaries <- e.auxiliaries + 1;
  let name =
    Printf.sprintf "%s-with-%d"
      (Core.short_name (Core.global core p.owner).name)
      e.auxiliaries
  in
  let auxiliary = add_function e outer name auxiliary_type in
  (* The clause body: the auxiliary function applied to the abstracted values. *)
  let variable level = Var (size - 1 - level) in
  let call = ref (Def auxiliary) in
  let apply argument = call := App (!call, argument) in
  for level = 0 to prefix - 1 do
    apply (variable level)
  done;
  List.iter (fun level -> apply (variable level)) first;
  Array.iter
    (fun item ->
      apply item.item_term;
      match item.item_equation with
      | Plain -> ()
      | Bound_equation _ -> (
          match builtin e "REFL" with
          | Some refl -> apply (Con refl)
          | None -> raise (Internal "REFL builtin"))
      | Rewrite_equation (proof, _, _) -> apply proof)
    items;
  List.iter (fun level -> apply (variable level)) second;
  (* The auxiliary function's own context: its parameters, then one defined
     slot for every parent slot that has a definition. *)
  let inner = ref outer in
  let type_ = ref (Core.global core auxiliary).type_value in
  for slot = 0 to prefix - 1 do
    type_ := instantiate_pi e !type_ (slot_value outer slot)
  done;
  for _ = prefix to total - 1 do
    match Core.force core !type_ with
    | VPi (binder, domain, closure) ->
        let variable = VRigid (!inner.level, []) in
        inner := bind e !inner "" binder domain;
        type_ := Core.instantiate core closure variable
    | _ -> raise (Internal "auxiliary telescope")
  done;
  let transport_env =
    List.mapi
      (fun index value ->
        let level = size - 1 - index in
        if level < prefix then value
        else if of_parent.(level) >= 0 then VRigid (of_parent.(level), [])
        else Core.zero_level)
      ctx.env
  in
  let transport value = Core.eval core transport_env (quote_here value) in
  let definitions = ref [] in
  List.iter
    (fun level ->
      if not (is_bound level) then (
        let value = transport (slot_value ctx level) in
        definitions := Core.quote core !inner.level value :: !definitions;
        of_parent.(level) <- !inner.level;
        inner :=
          define e !inner "" (binder_of level)
            (transport (slot_type ctx level))
            value))
    own;
  let exposed =
    List.rev
      (Array.to_list
         (Array.map
            (fun slot ->
              {
                exposed_slot = slot;
                exposed_visibility = Explicit;
                exposed_name = "w";
              })
            value_slots))
    @ List.map
        (fun exposed ->
          { exposed with exposed_slot = of_parent.(exposed.exposed_slot) })
        p.exposed
  in
  (* Equation names bound by [in] stay in scope in nested with-clauses. *)
  let equations =
    List.concat
      (List.mapi
         (fun index item ->
           match item.item_equation with
           | Bound_equation (binder, _) ->
               [
                 {
                   name = text e binder;
                   slot = equation_slots.(index);
                   token = binder;
                 };
               ]
           | Plain | Rewrite_equation _ -> [])
         (Array.to_list items))
    @ List.map
        (fun (binding : binding) ->
          { binding with slot = of_parent.(binding.slot) })
        p.equations
  in
  let problem =
    {
      ctx = !inner;
      flexible = prefix;
      target = !type_;
      rows = rows of_parent equations equation_slots (List.rev exposed);
      exposed;
      equations;
      owner = auxiliary;
      owner_token = token;
    }
  in
  e.nesting <- e.nesting + 1;
  let tree = compile e problem in
  e.nesting <- e.nesting - 1;
  let tree =
    List.fold_left (fun tree term -> Bound (term, tree)) tree !definitions
  in
  let rec wrap count tree =
    if count = 0 then tree else wrap (count - 1) (Bind tree)
  in
  install e auxiliary (wrap total tree);
  e.group <- (auxiliary, token) :: e.group;
  Body !call

let () =
  rewriting :=
    fun e p ctx (equation : Parse.expr) rhs ->
      let token = equation.first in
      let equality = equality_type e token in
      let term, type_ = infer e ctx equation in
      let term, type_ = insert_implicit e ctx term type_ in
      settle e;
      match Core.force e.core type_ with
      | VDef (id, spine) when id = equality -> (
          match arguments_of_spine spine with
          | [ level; carrier; left; right ] ->
              let size = ctx.level in
              let item =
                {
                  item_term = Core.quote e.core size left;
                  item_value = left;
                  item_type = carrier;
                  item_equation =
                    Rewrite_equation
                      ( term,
                        Core.quote e.core size level,
                        Core.quote e.core size right );
                }
              in
              abstract e p ctx token [ item ]
                (fun of_parent _ equation_slots _ ->
                  let refl =
                    match builtin e "REFL" with
                    | Some refl -> refl
                    | None -> raise (Internal "REFL builtin")
                  in
                  let bindings = ref [] in
                  List.iteri
                    (fun index name ->
                      let level = size - 1 - index in
                      if level >= p.flexible && name <> "" then
                        bindings :=
                          { name; slot = of_parent.(level); token } :: !bindings)
                    ctx.names;
                  [
                    {
                      rhs;
                      active =
                        [ (P_con ([ refl ], [], token), equation_slots.(0)) ];
                      bindings = !bindings;
                      dots = [];
                      rest = [];
                    };
                  ])
          | _ -> raise (Internal "equality arguments"))
      | other ->
          fail e token
            ("rewrite needs a proof of an equation, but this has type "
           ^ show e ctx other)

let () =
  with_abstraction :=
    fun e p ctx node ->
      node.used <- true;
      let items =
        List.map
          (fun (with_ : Parse.with_expr) ->
            let expr = with_.expression in
            let term, type_ = infer e ctx expr in
            let term, type_ = insert_implicit e ctx term type_ in
            settle e;
            let equation =
              match with_.binder with
              | None -> Plain
              | Some binder -> (
                  ignore (equality_type e binder);
                  match
                    Option.map (Core.force e.core) (type_of e ctx type_)
                  with
                  | Some (VSort (VUniverse level)) ->
                      Bound_equation (binder, Core.quote e.core ctx.level level)
                  | _ ->
                      fail e expr.first
                        "cannot determine the universe of this with-expression")
            in
            {
              item_term = term;
              item_value = eval e ctx term;
              item_type = type_;
              item_equation = equation;
            })
          node.withs
      in
      abstract e p ctx node.token items (fun _ equations _ exposed ->
          List.map
            (fun (child : node) ->
              let patterns =
                child.patterns
                @ List.map
                    (fun pattern ->
                      {
                        visibility = Explicit;
                        argument = None;
                        pattern;
                        origin = child.token;
                      })
                    child.with_patterns
              in
              let row =
                {
                  rhs = { node = child; rewrites = child.rewrites };
                  active = [];
                  bindings = [];
                  dots = [];
                  rest = [];
                }
              in
              let rec align row (exposed : exposed list)
                  (patterns : arg_pattern list) =
                match (exposed, patterns) with
                | [], [] -> row
                | [], extra :: _ ->
                    fail e extra.origin
                      "this with-clause has more patterns than its parent"
                | argument :: exposed, pattern :: rest
                  when argument.exposed_visibility = pattern.visibility
                       &&
                       match pattern.argument with
                       | None -> true
                       | Some name -> String.equal name argument.exposed_name ->
                    align
                      (absorb row (pattern.pattern, argument.exposed_slot))
                      exposed rest
                | argument :: exposed, _
                  when argument.exposed_visibility <> Explicit ->
                    align row exposed patterns
                | _ :: _, [] ->
                    fail e child.token
                      "this with-clause has fewer patterns than its parent"
                | _ :: _, pattern :: _ ->
                    fail e pattern.origin "unexpected hidden pattern"
              in
              let row = align row exposed patterns in
              { row with bindings = equations @ row.bindings })
            node.children)

(* Strict positivity. A datatype may occur in a constructor field only as the
   result of a function type or inside strictly positive parameters of an
   already defined datatype. *)

let rec occurs_in is_global variable depth term =
  let occurs = occurs_in is_global variable in
  match term with
  | Var index -> (
      match variable with
      | Some target -> index = target + depth
      | None -> false)
  | Def id -> is_global id
  | Con _ | Meta _ | Lit _ | Sort (Omega _) -> false
  | Lam (_, body) -> occurs (depth + 1) body
  | Pi (_, domain, body) -> occurs depth domain || occurs (depth + 1) body
  | App (fn, argument) -> occurs depth fn || occurs depth argument
  | Proj (record, _, _) -> occurs depth record
  | Sort (Universe level | Proposition level) -> occurs depth level

let rec strictly_positive e ~self is_global variable depth term =
  let occurs = occurs_in is_global variable in
  match term with
  | Pi (_, domain, codomain) ->
      (not (occurs depth domain))
      && strictly_positive e ~self is_global variable (depth + 1) codomain
  | Lam (_, body) ->
      strictly_positive e ~self is_global variable (depth + 1) body
  | _ -> (
      let head, arguments = Core.spine_view [] term in
      let absent () =
        List.for_all (fun argument -> not (occurs depth argument)) arguments
      in
      match head with
      | Def id when is_global id -> absent ()
      | Var index when variable = Some (index - depth) -> absent ()
      | Def id -> (
          match datatype_of e id with
          | Some info when info.defined ->
              List.for_all Fun.id
                (List.mapi
                   (fun position argument ->
                     if
                       position < Array.length info.positive
                       && info.positive.(position)
                     then
                       strictly_positive e ~self is_global variable depth
                         argument
                     else not (occurs depth argument))
                   arguments)
          | Some info when id = self ->
              (* A recursive occurrence may pass a parameter along unchanged
                 in its own position. *)
              List.for_all Fun.id
                (List.mapi
                   (fun position argument ->
                     match variable with
                     | Some target
                       when position = info.parameters - 1 - target
                            && argument = Var (target + depth) ->
                         true
                     | _ -> not (occurs depth argument))
                   arguments)
          | _ -> absent ())
      | _ -> not (occurs depth term))

let () =
  positivity :=
    fun e origins id ->
      let info = Option.get (datatype_of e id) in
      let pending other =
        other = id
        ||
        match datatype_of e other with
        | Some info -> not info.defined
        | None -> false
      in
      let positive = Array.make info.parameters true in
      Array.iteri
        (fun ordinal constructor ->
          let token = origins.(min ordinal (Array.length origins - 1)) in
          let fields = (constructor_of e constructor).fields in
          let rec skip count term =
            if count = 0 then term
            else
              match term with
              | Pi (_, _, body) -> skip (count - 1) body
              | _ -> raise (Internal "constructor parameter telescope")
          in
          let rec each depth remaining term =
            if remaining > 0 then
              match term with
              | Pi (_, domain, rest) ->
                  if
                    not (strictly_positive e ~self:id pending None depth domain)
                  then
                    fail e token
                      (Printf.sprintf
                         "%s is not strictly positive: it occurs to the left \
                          of an arrow or under an unknown operator in the \
                          constructor %s"
                         (Core.short_name (Core.global e.core id).name)
                         (Core.short_name (Core.global e.core constructor).name));
                  for parameter = 0 to info.parameters - 1 do
                    if
                      not
                        (strictly_positive e ~self:id
                           (fun _ -> false)
                           (Some (info.parameters - 1 - parameter))
                           depth domain)
                    then positive.(parameter) <- false
                  done;
                  each (depth + 1) (remaining - 1) rest
              | _ -> raise (Internal "constructor field telescope")
          in
          each 0 fields
            (skip info.parameters (Core.global e.core constructor).type_))
        info.constructors;
      info.positive <- positive

(* Termination: size-change analysis over structural orderings. *)

type order = Unknown | Le | Lt

let compose_order left right =
  match (left, right) with
  | Unknown, _ | _, Unknown -> Unknown
  | Lt, _ | _, Lt -> Lt
  | Le, Le -> Le

let better left right =
  match (left, right) with
  | Lt, _ | _, Lt -> Lt
  | Le, _ | _, Le -> Le
  | Unknown, Unknown -> Unknown

(* How a call argument relates to a parameter pattern of the caller. *)
let rec compare_size core size argument pattern =
  let argument = Core.force core argument in
  let pattern = Core.force core pattern in
  if Core.convertible core size argument pattern then Le
  else
    let applied () =
      match argument with
      | VRigid (variable, _ :: _) ->
          compare_size core size (VRigid (variable, [])) pattern
      | _ -> Unknown
    in
    match pattern with
    | VCon (constructor, fields) -> (
        if
          List.exists
            (fun field -> compare_size core size argument field <> Unknown)
            fields
        then Lt
        else
          match argument with
          | VCon (other, others)
            when other = constructor && List.length others = List.length fields
            ->
              let orders = List.map2 (compare_size core size) others fields in
              if List.mem Unknown orders then Unknown
              else if List.mem Lt orders then Lt
              else Le
          | _ -> applied ())
    | VLit (Nat number) when number > 0 ->
        if compare_size core size argument (VLit (Nat (number - 1))) <> Unknown
        then Lt
        else Unknown
    | _ -> applied ()

let rec tree_arity = function
  | Bind rest -> 1 + tree_arity rest
  | Bound (_, rest) -> tree_arity rest
  | Split { branches; _ } ->
      Array.fold_left
        (fun arity branch ->
          match branch with
          | Some (_, subtree) -> max arity (tree_arity subtree)
          | None -> arity)
        0 branches
  | Body _ | Unreachable -> 0

let () =
  termination :=
    fun e group ->
      let core = e.core in
      let functions =
        List.filter_map
          (fun (id, token) ->
            match (Core.global core id).definition with
            | Function ({ tree = Some tree; _ } as fn) ->
                Some (id, token, fn, tree)
            | _ -> None)
          group
      in
      let member id =
        List.exists (fun (other, _, _, _) -> other = id) functions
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
      let edges = Hashtbl.create 64 in
      let fresh = Queue.create () in
      let add caller callee matrix =
        let key = (caller, callee, matrix) in
        if not (Hashtbl.mem edges key) then (
          if Hashtbl.length edges >= 20_000 then (
            restore ();
            raise (Resource_exhausted Steps));
          Hashtbl.replace edges key ();
          Queue.add key fresh)
      in
      let record caller parameters size callee arguments =
        let rows = arity callee in
        let columns = List.length parameters in
        let matrix =
          Array.init rows (fun row ->
              match List.nth_opt arguments row with
              | None -> Array.make columns Unknown
              | Some argument ->
                  Array.of_list
                    (List.map
                       (fun parameter ->
                         compare_size core size argument parameter)
                       parameters))
        in
        add caller callee matrix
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
      (* [parameters] are the caller's parameter patterns as values. *)
      let rec calls caller parameters env size term =
        match term with
        | App _ | Def _ | Meta _ -> (
            let head, arguments = Core.spine_view [] term in
            match head with
            | Def callee when member callee ->
                record caller parameters size callee
                  (List.map (Core.eval core env) arguments);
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
      let patterns env size parameters =
        List.map (fun level -> List.nth env (size - 1 - level)) parameters
      in
      let rec walk caller tree env size parameters =
        match tree with
        | Bind rest ->
            walk caller rest
              (VRigid (size, []) :: env)
              (size + 1) (parameters @ [ size ])
        | Bound (term, rest) ->
            calls caller (patterns env size parameters) env size term;
            walk caller rest
              (Core.eval core env term :: env)
              (size + 1) parameters
        | Unreachable -> ()
        | Body term -> calls caller (patterns env size parameters) env size term
        | Split { slot; data; branches } ->
            let info = Option.get (datatype_of e data) in
            Array.iteri
              (fun ordinal branch ->
                match branch with
                | None -> ()
                | Some (count, subtree) -> (
                    let constructor = info.constructors.(ordinal) in
                    match Core.force core (List.nth env (size - 1 - slot)) with
                    | VRigid (variable, []) ->
                        let fields =
                          List.init count (fun index ->
                              VRigid (size + index, []))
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
                        let refined =
                          List.map
                            (fun current ->
                              Core.eval core substituted
                                (Core.quote core total current))
                            substituted
                        in
                        walk caller subtree refined total parameters
                    | VCon (found, fields) when found = constructor ->
                        walk caller subtree (fields @ env) (size + count)
                          parameters
                    | VLit (Nat number) -> (
                        match (builtin e "ZERO", builtin e "SUC") with
                        | Some zero, _ when constructor = zero && number = 0 ->
                            walk caller subtree env size parameters
                        | _, Some suc when constructor = suc && number > 0 ->
                            walk caller subtree
                              (VLit (Nat (number - 1)) :: env)
                              (size + 1) parameters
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
                          walk caller subtree (!fields @ env) (size + count)
                            parameters))
              branches
      in
      (try List.iter (fun (id, _, _, tree) -> walk id tree [] 0 []) functions
       with error ->
         restore ();
         raise error);
      restore ();
      (* Close the call graph under composition. *)
      let compose (first : order array array) (second : order array array) =
        (* [first] relates the middle function's arguments to the caller's
           parameters; [second] relates the callee's arguments to the middle
           function's parameters. *)
        let columns =
          if Array.length first = 0 then 0 else Array.length first.(0)
        in
        Array.map
          (fun (row : order array) ->
            Array.init columns (fun column ->
                let best = ref Unknown in
                Array.iteri
                  (fun middle order ->
                    if middle < Array.length first then
                      best :=
                        better !best
                          (compose_order order first.(middle).(column)))
                  row;
                !best))
          second
      in
      while not (Queue.is_empty fresh) do
        let caller, middle, first = Queue.pop fresh in
        let known = Hashtbl.fold (fun key () keys -> key :: keys) edges [] in
        List.iter
          (fun (other_caller, other_callee, matrix) ->
            if other_caller = middle then
              add caller other_callee (compose first matrix);
            if other_callee = caller then
              add other_caller middle (compose matrix first))
          known
      done;
      Hashtbl.iter
        (fun (caller, callee, (matrix : order array array)) () ->
          if caller = callee && compose matrix matrix = matrix then (
            let decreasing = ref false in
            Array.iteri
              (fun index (row : order array) ->
                if index < Array.length row && row.(index) = Lt then
                  decreasing := true)
              matrix;
            if not !decreasing then
              let token =
                match
                  List.find_opt (fun (id, _, _, _) -> id = caller) functions
                with
                | Some (_, token, _, _) -> token
                | None -> 0
              in
              fail e token
                (Printf.sprintf
                   "termination checking failed for %s: a recursive call does \
                    not decrease any argument"
                   (Core.short_name (Core.global core caller).name))))
        edges
