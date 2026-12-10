open Core
open Context
open Session
open Operators
open Metas
open Patterns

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

(* Put variables for the metavariables [metas], the first outermost, into a
   term that moves under one new binder for each of them. A metavariable is
   applied to the variables in scope where it was made; the variable stands
   for the whole application. *)
let abstract_metas metas term =
  let count = List.length metas in
  let rec position meta index = function
    | [] -> None
    | other :: rest ->
        if Int.equal other meta then Some index
        else position meta (index + 1) rest
  in
  let rec head = function
    | Meta meta -> position meta 0 metas
    | App (fn, _) -> head fn
    | _ -> None
  in
  let rec go depth term =
    match head term with
    | Some index -> Var (depth + count - 1 - index)
    | None -> (
        match term with
        | Var index -> if index >= depth then Var (index + count) else term
        | Def _ | Con _ | Meta _ | Lit _ -> term
        | Lam (binder, body) -> Lam (binder, go (depth + 1) body)
        | Pi (binder, domain, body) ->
            Pi (binder, go depth domain, go (depth + 1) body)
        | App (fn, argument) -> App (go depth fn, go depth argument)
        | Proj (record, field, projection) ->
            Proj (go depth record, field, projection)
        | Sort (Universe level) -> Sort (Universe (go depth level))
        | Sort (Proposition level) -> Sort (Proposition (go depth level))
        | Sort (Omega _) -> term)
  in
  go 0 term

let rec bind_generalized e ctx bound index =
  if List.exists (fun (other, _) -> Int.equal other index) !bound then ctx
  else
    let variable = e.session.generalizables.(index) in
    let dependencies =
      in_source e variable (fun origin ->
          List.rev (generalized origin ctx [] variable.variable_type []))
    in
    let ctx =
      List.fold_left
        (fun ctx index -> bind_generalized e ctx bound index)
        ctx dependencies
    in
    let mark = Core.meta_count e.core in
    let type_ =
      in_source e variable (fun origin ->
          fst (Expression.check_type origin ctx variable.variable_type))
    in
    settle e;
    (* A level that the type leaves open, as in [Whatever : Set _], is
       generalized as well: it becomes a hidden level before the variable. *)
    let open_levels =
      List.filter_map
        (fun obligation ->
          match
            ( Core.force e.core obligation.obligation_meta,
              Core.force e.core obligation.obligation_type )
          with
          | VFlex (meta, _), VDef (id, [])
            when meta >= mark && id = Core.level_type ->
              Some (meta, obligation)
          | _ -> None)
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
          abstract_metas (List.map fst levels) (quote e ctx (eval e ctx type_))
        in
        (* The metavariables themselves are of no further use. *)
        List.iter
          (fun (_, obligation) ->
            Core.equate e.core obligation.obligation_ctx.level
              obligation.obligation_meta Core.zero_level)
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
let bind_parameters ?(generalize = false) e ctx (params : Parse.binding list) =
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
      (match binding.pattern with
      | Some pattern ->
          unsupported e pattern.first "a pattern in a parameter telescope"
      | None -> ());
      List.fold_left
        (fun ctx name ->
          Core.set_origin e.core name;
          let type_ =
            match binding.type_ with
            | Some type_ -> eval e ctx (fst (Expression.check_type e ctx type_))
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
  let unused = e.sorts_unused in
  e.sorts_unused <- true;
  let term, sort = Expression.check_type e inner type_ in
  e.sorts_unused <- unused;
  (close_above ctx.level inner term, sort, inner.level - ctx.level)

let function_of e name =
  if String.equal name "_" then
    Option.map fst
      (List.find_opt
         (fun (_, token) -> (Lex.token e.tokens token).#kind = Lex.Underscore)
         e.pending)
  else
    match Scope.find e.scope name with
    | Some { entity = Global (id, _, _); _ } when is_pending e id -> Some id
    | _ -> None

let end_group e =
  if e.pending = [] && e.nesting = 0 && e.group <> [] then (
    let group = e.group in
    e.group <- [];
    Termination.check e group)

let define_function e ctx id token nodes =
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
    Clauses.compile e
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
  (* Metavariables left open by the signature must be solved by now. *)
  let own, others =
    List.partition (fun (other, _, _) -> other = id) e.deferred
  in
  e.deferred <- others;
  finish_declaration e mark
    ~also:(List.map (fun (_, first, limit) -> (first, limit)) own);
  let rec wrap count tree =
    if count = 0 then tree else wrap (count - 1) (Bind tree)
  in
  install e id (wrap ctx.level tree);
  e.pending <- List.filter (fun (other, _) -> other <> id) e.pending;
  e.group <- (id, token) :: e.group;
  end_group e

let infer_definition e ctx name token (clause : Parse.clause) =
  match (clause.rhs, clause.where_) with
  | Some rhs, None ->
      let mark = Core.meta_count e.core in
      let term, type_ = Expression.infer e ctx rhs in
      finish_declaration e mark;
      let id = add_function e ctx name (quote e ctx type_) in
      let rec wrap count tree =
        if count = 0 then tree else wrap (count - 1) (Bind tree)
      in
      install e id (wrap ctx.level (Body term));
      declare e name (Global (id, ctx.level, 0));
      e.group <- (id, token) :: e.group;
      end_group e
  | _ -> fail e token ("missing type signature for " ^ name)

(* Define a function from its clauses. Clauses that project the result
   define it field by field, each field as a function of its own. *)
let rec define_group e ctx id name head mine =
  if not (List.exists Copatterns.projected mine) then
    define_function e ctx id head (build_nodes e ctx name mine None)
  else
    let mark = Core.meta_count e.core in
    let parts = Copatterns.plan e ctx id name head mine in
    Copatterns.define e parts (fun (part : Copatterns.part) ->
        define_group e ctx part.auxiliary part.name part.token part.clauses);
    let own, others =
      List.partition (fun (other, _, _) -> other = id) e.deferred
    in
    e.deferred <- others;
    finish_declaration e mark
      ~also:(List.map (fun (_, first, limit) -> (first, limit)) own);
    e.pending <- List.filter (fun (other, _) -> other <> id) e.pending;
    e.group <- (id, head) :: e.group;
    end_group e

let rec define_clauses e ctx clauses =
  match clauses with
  | [] -> ()
  | (token, (clause : Parse.clause), first) :: _ -> (
      match lhs_root first with
      | None -> fail e token "an ellipsis needs a preceding with clause"
      | Some (name, head) ->
          let rec own taken = function
            | ((_, _, lhs) as entry) :: rest
              when match lhs_root lhs with
                   | None -> true
                   | Some (other, _) -> String.equal other name ->
                own (entry :: taken) rest
            | rest -> (List.rev taken, rest)
          in
          let mine, rest = own [] clauses in
          (match function_of e name with
          | Some id -> define_group e ctx id name head mine
          | None ->
              if Spellings.mem name e.declared then
                fail e head ("duplicate definition of " ^ name)
              else if
                (match first with Lhs_name (_, _, []) -> true | _ -> false)
                && List.length mine = 1
                && clause.withs = [] && clause.rewrites = []
                && clause.with_patterns = []
              then infer_definition e ctx name head clause
              else fail e head ("missing type signature for " ^ name));
          define_clauses e ctx rest)

let declare_signature e ctx ~postulate name (type_ : Parse.expr) =
  let mark = Core.meta_count e.core in
  let term, _, _ = signature e ctx type_ in
  (* The clauses of a function may still determine parts of its signature. *)
  finish_declaration ~defer:(not postulate) e mark;
  let limit = Core.meta_count e.core in
  let anonymous = (Lex.token e.tokens name).#kind = Lex.Underscore in
  let spelling = if anonymous then "_" else text e name in
  if (not anonymous) && Spellings.mem spelling e.declared then
    fail e name ("duplicate definition of " ^ spelling);
  let id = add_function e ctx spelling term in
  if postulate then (Core.global e.core id).definition <- Axiom
  else (
    e.pending <- (id, name) :: e.pending;
    if limit > mark then e.deferred <- (id, mark, limit) :: e.deferred);
  (* [_ : T] followed by [_ = e] checks a term without naming it. *)
  if not anonymous then declare e spelling (Global (id, ctx.level, 0))

let declare_variable e name (type_ : Parse.expr) =
  let session = e.session in
  if session.generalizable_count = Array.length session.generalizables then (
    let capacity = max 16 (2 * session.generalizable_count) in
    let grown =
      Array.make capacity
        {
          variable = "";
          variable_tokens = e.tokens;
          variable_path = e.path;
          variable_scope = Scope.empty ();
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
