open Core
open Context
open Session
open Operators
open Metas

(* Generalizable variables. A name declared in a [variable] block may be
   used in a signature without being bound there; it becomes a hidden
   argument of what the signature declares. *)

(* Extend the context with a declaration telescope. Untyped binders get a
   metavariable type that the rest of the declaration must determine. *)
(* Generalizable variables mentioned by a signature, in order of first use. *)
let rec generalized e ctx bound (expr : Parse.expr) found =
  match expr.form with
  | Parse.Ident when expr.first = expr.last -> (
      let name = text e expr.first in
      if List.exists (String.equal name) bound || local 0 name ctx.names >= 0
      then found
      else
        match Scope.find e.scope name with
        | Some { entity = Generalizable index; _ }
          when not (List.exists (Int.equal index) found) ->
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

(* Elaborate in the source a generalizable variable was declared in: its
   tokens, path, and scope. The state is copied for that; what the
   elaboration records in the copy is carried back, so that the obligations
   of the variable's type are settled like any other. *)
let in_source e (variable : generalizable) run =
  let origin =
    {
      e with
      tokens = variable.variable_tokens;
      path = variable.variable_path;
      scope = variable.variable_scope;
    }
  in
  let result = run origin in
  e.obligations <- origin.obligations;
  e.auxiliaries <- origin.auxiliaries;
  e.pending <- origin.pending;
  e.group <- origin.group;
  e.deferred <- origin.deferred;
  result

(* A level that the type of a generalizable variable leaves open, made since
   [mark], as a metavariable over the variables of [outer] alone. One made
   under a binder of the type is first restricted to those. *)
let open_level e (outer : ctx) mark obligation =
  match
    ( Core.force e.core obligation.obligation_meta,
      Core.force e.core obligation.obligation_type )
  with
  | VFlex (meta, spine), VDef (id, []) when meta >= mark && id = Core.level_type
    -> (
      if List.length spine = outer.level then Some meta
      else
        let restricted = eval e outer (fresh_meta e outer) in
        let depth = Core.depth e.core in
        (try
           Core.equate e.core obligation.obligation_ctx.level
             obligation.obligation_meta restricted
         with Mismatch -> Core.restore_depth e.core depth);
        match
          ( Core.force e.core restricted,
            Core.force e.core obligation.obligation_meta )
        with
        | VFlex (fresh, _), VFlex (found, _) when Int.equal fresh found ->
            Some fresh
        | _ -> None)
  | _ -> None

let rec spine term arguments =
  match term with
  | App (fn, argument) -> spine fn (argument :: arguments)
  | head -> (head, arguments)

(* Put variables for the metavariables [metas], the first outermost, into a
   term that moves under one new binder for each of them. A metavariable is
   applied to the [arity] variables in scope where it was made; the variable
   stands for that application. *)
let abstract_metas ~arity metas term =
  let count = List.length metas in
  let rec position meta index = function
    | [] -> None
    | other :: rest ->
        if Int.equal other meta then Some index
        else position meta (index + 1) rest
  in
  let rec go depth term =
    match term with
    | Var index -> if index >= depth then Var (index + count) else term
    | Def _ | Con _ | Lit _ -> term
    | Meta _ | App _ -> (
        let head, arguments = spine term [] in
        let apply head arguments =
          List.fold_left
            (fun fn argument -> App (fn, go depth argument))
            head arguments
        in
        match head with
        | Meta meta -> (
            match position meta 0 metas with
            | Some index when List.length arguments >= arity ->
                apply (Var (depth + count - 1 - index)) (drop arity arguments)
            | _ -> apply head arguments)
        | _ -> apply (go depth head) arguments)
    | Lam (binder, body) -> Lam (binder, go (depth + 1) body)
    | Pi (binder, domain, body) ->
        Pi (binder, go depth domain, go (depth + 1) body)
    | Proj (record, field, projection) ->
        Proj (go depth record, field, projection)
    | Sort (Universe level) -> Sort (Universe (go depth level))
    | Sort (Proposition level) -> Sort (Proposition (go depth level))
    | Sort (Omega _) -> term
  in
  go 0 term

(* A term with the metavariables that are solved replaced by what they were
   solved to. Only what stands under such a metavariable is normalized. *)
let zonk e (ctx : ctx) term =
  let core = e.core in
  let rec go level env term =
    match term with
    | Var _ | Def _ | Con _ | Lit _ -> term
    | Meta _ | App _ -> (
        match (fst (spine term []), term) with
        | Meta meta, _ when Core.meta_solved core meta ->
            Core.quote core level (Core.eval core env term)
        | _, App (fn, argument) -> App (go level env fn, go level env argument)
        | _ -> term)
    | Lam (binder, body) ->
        Lam (binder, go (level + 1) (VRigid (level, []) :: env) body)
    | Pi (binder, domain, body) ->
        Pi
          ( binder,
            go level env domain,
            go (level + 1) (VRigid (level, []) :: env) body )
    | Proj (record, field, projection) ->
        Proj (go level env record, field, projection)
    | Sort (Universe inner) -> Sort (Universe (go level env inner))
    | Sort (Proposition inner) -> Sort (Proposition (go level env inner))
    | Sort (Omega _) -> term
  in
  go ctx.level ctx.env term

(* The first application of an unsolved metavariable that [wanted] accepts,
   and how many binders it stands under. *)
let find_meta e wanted term =
  let rec go depth term =
    match term with
    | Var _ | Def _ | Con _ | Lit _ | Sort (Omega _) -> None
    | Meta _ | App _ -> (
        let head, arguments = spine term [] in
        match head with
        | Meta meta when (not (Core.meta_solved e.core meta)) && wanted meta ->
            Some (meta, term, depth)
        | _ ->
            List.fold_left
              (fun found argument ->
                match found with None -> go depth argument | found -> found)
              (match head with Meta _ -> None | head -> go depth head)
              arguments)
    | Lam (_, body) -> go (depth + 1) body
    | Pi (_, domain, body) -> (
        match go depth domain with
        | None -> go (depth + 1) body
        | found -> found)
    | Proj (record, _, _) -> go depth record
    | Sort (Universe level | Proposition level) -> go depth level
  in
  go 0 term

(* Other metavariables that a signature leaves open, such as the level in
   [… → Set _], are solved later by the clauses, and their solutions may
   need the generalized arguments. Each is replaced by a new metavariable
   that takes those as well. *)
let rescope e (ctx : ctx) generalized term =
  let core = e.core in
  let outer meta =
    Core.eval core ctx.env
      (List.fold_left
         (fun fn slot -> App (fn, Var (ctx.level - 1 - slot)))
         (Meta meta)
         (List.init ctx.level Fun.id))
  in
  let arguments = List.rev_map (fun meta -> EApp (outer meta)) generalized in
  let rec go seen term =
    let term = zonk e ctx term in
    match
      find_meta e
        (fun meta ->
          (not (List.mem meta generalized))
          && (not (List.mem meta seen))
          && not (Core.meta_frozen core meta))
        term
    with
    | None -> term
    | Some (meta, occurrence, depth) -> (
        let level = ctx.level + depth in
        let env =
          List.init depth (fun index -> VRigid (level - 1 - index, []))
          @ ctx.env
        in
        match Core.eval core env occurrence with
        | VFlex (found, spine) when Int.equal found meta -> (
            let origin = Core.origin core in
            Core.set_origin core (Core.meta_origin core meta);
            let wider = Core.fresh_meta core in
            Core.set_origin core origin;
            let saved = Core.depth core in
            try
              Core.equate core level
                (VFlex (meta, spine))
                (VFlex (wider, arguments @ spine));
              go (wider :: meta :: seen) term
            with Mismatch ->
              Core.restore_depth core saved;
              go (wider :: meta :: seen) term)
        | _ -> go (meta :: seen) term)
  in
  go [] term

(* Make hidden arguments of the metavariables for generalizable variables
   that the signature left unsolved, in the order they were made: a variable
   after the variables its type mentions. *)
let generalize e (ctx : ctx) (g : generalization) term =
  let variables =
    List.filter
      (fun (meta, _, _) -> not (Core.meta_solved e.core meta))
      (List.rev g.created)
  in
  match variables with
  | [] -> (term, 0)
  | _ ->
      (* A variable comes after those its type mentions. They were made in
         that order, but an equation may have made an earlier type mention a
         later variable. *)
      let variables =
        let mentions (_, _, type_) (other, _, _) =
          find_meta e (Int.equal other) (quote e ctx type_) <> None
        in
        let rec order placed waiting =
          match
            List.partition
              (fun variable -> not (List.exists (mentions variable) waiting))
              waiting
          with
          | [], _ -> List.rev_append placed waiting
          | ready, [] -> List.rev_append placed ready
          | first :: _, _ ->
              order (first :: placed)
                (List.filter (fun variable -> variable != first) waiting)
        in
        order [] variables
      in
      let metas = List.map (fun (meta, _, _) -> meta) variables in
      let term = rescope e ctx metas term in
      let arity = ctx.level in
      let rec binders earlier = function
        | [] -> []
        | (meta, name, type_) :: rest ->
            ( { name; visibility = Implicit; irrelevant = false },
              abstract_metas ~arity (List.rev earlier) (quote e ctx type_) )
            :: binders (meta :: earlier) rest
      in
      let body = abstract_metas ~arity metas term in
      (* From here on such a metavariable stands for the argument. *)
      List.iter (Core.freeze_meta e.core) metas;
      ( List.fold_right
          (fun (binder, type_) body -> Pi (binder, type_, body))
          (binders [] variables) body,
        List.length variables )

(* The metavariable that stands for a generalizable variable in the
   signature being elaborated. The variables its type mentions are made for
   it alone, and named after it. *)
let instance e index =
  match e.generalizing with
  | None -> raise (Internal "no signature is being generalized")
  | Some g -> (
      match
        List.find_opt (fun (other, _, _) -> Int.equal other index) g.instances
      with
      | Some (_, meta, type_) -> (meta, type_)
      | None ->
          let variable = e.session.generalizables.(index) in
          let name =
            if g.owner = "" then variable.variable
            else g.owner ^ "." ^ variable.variable
          in
          let instances = g.instances and owner = g.owner in
          g.instances <- [];
          g.owner <- name;
          let mark = Core.meta_count e.core in
          (* The type means what it meant where the variable was declared:
             a name in it is not a variable bound around the signature. *)
          let anonymous =
            { g.outer with names = List.map (fun _ -> "") g.outer.names }
          in
          let term =
            in_source e variable (fun origin ->
                fst
                  (Expression.check_type origin anonymous variable.variable_type))
          in
          g.instances <- instances;
          g.owner <- owner;
          settle e;
          (* A level that the type leaves open, as in [Whatever : Set _], is
             generalized with the variable. *)
          List.iter
            (fun obligation ->
              match open_level e g.outer mark obligation with
              | Some meta
                when not
                       (List.exists
                          (fun (other, _, _) -> Int.equal other meta)
                          g.created) ->
                  let type_ = VDef (Core.level_type, []) in
                  Core.keep_meta e.core meta;
                  Hashtbl.replace e.session.kept_types meta
                    (g.outer.level, type_);
                  g.created <- (meta, name ^ ".ℓ", type_) :: g.created
              | _ -> ())
            (List.rev e.obligations);
          let type_ = eval e g.outer term in
          Core.set_origin e.core g.token;
          let meta = eval e g.outer (typed_meta e g.outer g.token type_) in
          (match meta with
          | VFlex (id, _) ->
              Core.keep_meta e.core id;
              Hashtbl.replace e.session.kept_types id (g.outer.level, type_);
              g.created <- (id, name, type_) :: g.created
          | _ -> raise (Internal "a generalizable variable's metavariable"));
          g.instances <- (index, meta, type_) :: g.instances;
          (meta, type_))

(* Whether a generalizable variable is declared to be a level. *)
let is_level e (ctx : ctx) index =
  let variable = e.session.generalizables.(index) in
  match variable.variable_type.form with
  | Parse.Ident -> (
      let anonymous = { ctx with names = List.map (fun _ -> "") ctx.names } in
      match
        Core.force e.core
          (eval e ctx
             (in_source e variable (fun origin ->
                  fst
                    (Expression.check_type origin anonymous
                       variable.variable_type))))
      with
      | VDef (id, []) -> id = Core.level_type
      | _ -> false)
  | _ -> false

let rec bind_generalized e ctx bound index =
  if List.exists (fun (other, _) -> Int.equal other index) !bound then ctx
  else
    let variable = e.session.generalizables.(index) in
    let dependencies =
      in_source e variable (fun origin ->
          List.rev (generalized origin ctx [] variable.variable_type []))
    in
    (* A level that the type mentions is this variable's own: [A] and [B]
       of type [Set a] each get one. It goes by its name while the type is
       elaborated and has none afterwards. Other variables the type mentions
       are shared with the rest of the telescope. *)
    let own, shared = List.partition (is_level e ctx) dependencies in
    let ctx =
      List.fold_left
        (fun ctx index -> bind_generalized e ctx bound index)
        ctx shared
    in
    let first_own = ctx.level in
    let ctx =
      List.fold_left
        (fun ctx index ->
          let level = e.session.generalizables.(index) in
          bind e ctx level.variable
            {
              name = variable.variable ^ "." ^ level.variable;
              visibility = Implicit;
              irrelevant = false;
            }
            (VDef (Core.level_type, [])))
        ctx own
    in
    let mark = Core.meta_count e.core in
    let type_ =
      in_source e variable (fun origin ->
          fst (Expression.check_type origin ctx variable.variable_type))
    in
    let ctx =
      {
        ctx with
        names =
          List.mapi
            (fun position name ->
              if ctx.level - 1 - position >= first_own then "" else name)
            ctx.names;
      }
    in
    settle e;
    (* A level that the type leaves open, as in [Whatever : Set _], is
       generalized as well: it becomes a hidden level before the variable. *)
    let open_levels =
      List.filter_map
        (fun obligation ->
          Option.map
            (fun meta -> (meta, obligation))
            (open_level e ctx mark obligation))
        e.obligations
      |> List.sort_uniq (fun (left, _) (right, _) -> Int.compare left right)
    in
    bound := (index, ()) :: !bound;
    let binder name = { name; visibility = Implicit; irrelevant = false } in
    match open_levels with
    | [] ->
        bind e ctx variable.variable (binder variable.variable)
          (eval e ctx type_)
    | levels ->
        let term =
          abstract_metas ~arity:ctx.level (List.map fst levels)
            (quote e ctx (eval e ctx type_))
        in
        (* The metavariables themselves are of no further use. *)
        List.iter
          (fun (_, obligation) ->
            Core.equate e.core obligation.obligation_ctx.level
              (Core.force e.core obligation.obligation_meta)
              Core.zero_level)
          levels;
        let ctx =
          List.fold_left
            (fun ctx _ ->
              bind e ctx "" (binder "ℓ") (VDef (Core.level_type, [])))
            ctx levels
        in
        bind e ctx variable.variable (binder variable.variable)
          (eval e ctx term)

(* Bind the parameters of a module or a datatype. With [generalize], the
   generalizable variables that the parameters' types mention become hidden
   parameters before all of them, as they would become hidden arguments of a
   signature. A name that an earlier parameter binds is that parameter. *)
let bind_parameters ?(generalize = false) ?(patterns = false) ?local e ctx
    (params : Parse.binding list) =
  let ctx =
    if not generalize then ctx
    else
      let _, found =
        List.fold_left
          (fun (bound, found) (binding : Parse.binding) ->
            let found =
              match binding.type_ with
              | Some type_ -> generalized e ctx bound type_ found
              | None -> found
            in
            (List.map (text e) binding.names @ bound, found))
          ([], []) params
      in
      let bound = ref [] in
      List.fold_left
        (fun ctx index -> bind_generalized e ctx bound index)
        ctx (List.rev found)
  in
  List.fold_left
    (fun ctx (binding : Parse.binding) ->
      let bind_one ctx spelling type_ =
        bind e ctx
          (if spelling = "_" then "" else spelling)
          {
            name = spelling;
            visibility = visibility_of binding.visibility;
            irrelevant = binding.irrelevant;
          }
          type_
      in
      let type_of_binding ctx =
        match binding.type_ with
        | Some type_ -> eval e ctx (fst (Expression.check_type e ctx type_))
        | None -> eval e ctx (fresh_meta e ctx)
      in
      match (binding.local, binding.pattern) with
      | Some declaration, _ -> (
          (* [(open M e)]: [local] elaborates it where it stands. *)
          match local with
          | Some elaborate -> elaborate ctx declaration
          | None ->
              unsupported e declaration.token "a declaration in this telescope")
      | None, Some pattern when not patterns ->
          unsupported e pattern.first "a pattern in a parameter telescope"
      | None, Some pattern ->
          (* [((a , b) : T)] and [(p@(a , b) : T)]: one parameter, and names
             for its parts that are definitions inside the module. *)
          Core.set_origin e.core pattern.first;
          let type_ = type_of_binding ctx in
          let inner =
            bind_one ctx
              (match binding.names with
              | name :: _ -> binder_spelling e name
              | [] -> "_")
              type_
          in
          let private_ = e.private_ and defined = e.defined in
          e.private_ <- true;
          e.defined <- [];
          Binders.bind_pattern e inner
            (tree_of ~sections:false e inner pattern)
            (Var 0) type_;
          let inner = hide e.defined inner in
          e.private_ <- private_;
          e.defined <- defined;
          inner
      | None, None ->
          List.fold_left
            (fun ctx name ->
              Core.set_origin e.core name;
              bind_one ctx (binder_spelling e name) (type_of_binding ctx))
            ctx binding.names)
    ctx params

(* Elaborate a signature in the section context and return its type over that
   context. The generalizable variables it mentions are metavariables while
   it is elaborated; those that are left become hidden arguments. *)
let signature e (ctx : ctx) (type_ : Parse.expr) =
  let enclosing = e.generalizing in
  let g =
    {
      outer = ctx;
      token = type_.first;
      instances = [];
      created = [];
      owner = "";
    }
  in
  e.generalizing <- Some g;
  let unused = e.sorts_unused in
  e.sorts_unused <- true;
  let term, sort = Expression.check_type e ctx type_ in
  e.sorts_unused <- unused;
  settle e;
  e.generalizing <- enclosing;
  let term, count = generalize e ctx g term in
  (term, sort, count)
