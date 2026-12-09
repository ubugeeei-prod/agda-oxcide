open Core
open Context
open Session
open Operators
open Metas
open Heads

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
          | Some term when Kernel.verify e ctx term expected -> term
          | _ -> fail e expr.first "unsolved goal"))
  | Parse.Let (declarations, body) ->
      fst
        (e.hooks.local_block_term e ctx declarations (fun ctx ->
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
              e.hooks.extended_lambda e ctx expr expected
          | Parse.Record_expr fields -> check_record e ctx expr fields expected
          | Parse.Ident | Parse.Raw_app _ ->
              check_tree e ctx (tree_of e ctx expr) expected
          | _ ->
              let term, inferred = infer e ctx expr in
              let term, inferred = insert_implicit e ctx term inferred in
              unify e ctx expr.first inferred expected;
              term))

and check_lambda e ctx token names body expected =
  match names with
  | [] -> check e ctx body expected
  | (name, _, _, _, _, Some _) :: _ ->
      unsupported e name "a pattern in a lambda binder"
  | (name, spelling, visibility, annotation, _, None) :: rest -> (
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
      | VFlex _
        when refine_to_function e ctx name
               { name = spelling; visibility; irrelevant = false }
               expected ->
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
      (* [.A → B] is a function whose argument is irrelevant, and
         [{{A}} → B] one whose argument is an instance of [A]. *)
      let domain, irrelevant, visibility =
        match domain.form with
        | Parse.Dot inner -> (inner, true, Explicit)
        | Parse.Double_braces ({ form; _ } as inner)
          when match form with Parse.Named _ -> false | _ -> true ->
            (inner, false, Instance)
        | _ -> (domain, false, Explicit)
      in
      let domain_term, domain_sort = check_type e ctx domain in
      let binder = { name = "_"; visibility; irrelevant } in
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
  | (name, spelling, visibility, annotation, irrelevant, pattern) :: rest ->
      Core.set_origin e.core name;
      let domain_term, domain_sort =
        match annotation with
        | Some annotation -> check_type e ctx annotation
        | None ->
            let sort = VUniverse (eval e ctx (fresh_meta e ctx)) in
            (typed_meta e ctx name (VSort sort), sort)
      in
      let binder = { name = spelling; visibility; irrelevant } in
      let domain = eval e ctx domain_term in
      let inner =
        bind e ctx (if spelling = "_" then "" else spelling) binder domain
      in
      let codomain_term, codomain_sort =
        match pattern with
        | None -> pi_type e inner rest body
        | Some pattern ->
            (* The names of the pattern are definitions local to the rest of
               the type. *)
            let scope = e.scope and exports = e.exports in
            let defined = e.defined and declared = e.declared in
            let private_ = e.private_ in
            e.private_ <- true;
            e.defined <- [];
            bind_pattern e inner
              (tree_of ~sections:false e inner pattern)
              (Var 0) domain;
            (* They shadow variables of the same name, as a binder would. *)
            let result = pi_type e (hide e.defined inner) rest body in
            e.scope <- scope;
            e.exports <- exports;
            e.defined <- defined;
            e.declared <- declared;
            e.private_ <- private_;
            result
      in
      ( Pi (binder, domain_term, codomain_term),
        function_sort e ctx domain_sort codomain_sort )

(* Take a value of a record type apart by a constructor pattern. A record
   with eta is its constructor applied to its projections, so the pattern
   cannot fail: each name it binds becomes a definition, local to what
   follows, whose value is the projection. *)
and bind_pattern e ctx (tree : Parse.expr Mixfix.tree) term type_ =
  let variable (atom : Parse.expr) =
    let spelling = text e atom.first in
    let id = add_function e ctx spelling (quote e ctx type_) in
    let rec wrap count tree =
      if count = 0 then tree else wrap (count - 1) (Bind tree)
    in
    install e id (wrap ctx.level (Body term));
    declare e spelling (Global (id, ctx.level))
  in
  let constructor token name arguments =
    match (Scope.find e.scope name, Core.force e.core type_) with
    | Some { entity = Constructors ids; _ }, VDef (data, _) -> (
        match datatype_of e data with
        | Some ({ record = true; eta = true; _ } as info)
          when List.mem info.constructors.(0) ids ->
            if List.length arguments <> Array.length info.projections then
              unsupported e token
                "a pattern binder that does not name every field";
            let value = eval e ctx term in
            List.iteri
              (fun field argument ->
                let projection = info.projections.(field) in
                let part = Core.project e.core value field projection in
                match type_of e ctx part with
                | Some field_type ->
                    bind_pattern e ctx argument
                      (Proj (term, field, projection))
                      field_type
                | None -> fail e token "the type of this field is not known")
              arguments
        | _ ->
            fail e token
              "a pattern binder needs the constructor of a record with eta")
    | Some { entity = Constructors _; _ }, _ ->
        fail e token
          "a pattern binder needs the constructor of a record with eta"
    | _ -> fail e token ("not a constructor: " ^ name)
  in
  match tree with
  | Mixfix.Leaf { form = Parse.Paren inner; _ } ->
      bind_pattern e ctx (tree_of ~sections:false e ctx inner) term type_
  | Mixfix.Leaf { form = Parse.Underscore; _ } -> ()
  | Mixfix.Leaf ({ form = Parse.Ident; _ } as atom) when atom.first = atom.last
    -> (
      match Scope.find e.scope (text e atom.first) with
      | Some { entity = Constructors _; _ } ->
          constructor atom.first (text e atom.first) []
      | _ -> variable atom)
  | Mixfix.Operator (name, origin, arguments) ->
      constructor origin.first name arguments
  | Mixfix.Apply (Mixfix.Leaf ({ form = Parse.Ident; _ } as head), arguments)
    when head.first = head.last ->
      constructor head.first (text e head.first) arguments
  | tree -> fail e (tree_token tree) "this is not a pattern for a binder"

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
      (* The type of an underscore is unknown too, but the two stay linked:
         the type of its solution determines it. *)
      let type_ = eval e ctx (fresh_meta e ctx) in
      (typed_meta e ctx expr.first type_, type_)
  | Parse.Lambda (bindings, body) ->
      infer_lambda e ctx (lambda_names e bindings) body
  | Parse.Let (declarations, body) ->
      e.hooks.local_block_term e ctx declarations (fun ctx -> infer e ctx body)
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
  | (name, _, _, _, _, Some _) :: _ ->
      unsupported e name "a pattern in a lambda binder"
  | (name, spelling, visibility, annotation, irrelevant, None) :: rest ->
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
  | Mixfix.Section (Mixfix.Before, name, origin, arguments) ->
      (* [(_∙ e)]: the function of the operand that is not there. The token
         [_∙] itself names that operand inside the function, which cannot
         clash: a variable of that name would not have been read as a
         section. *)
      let spelling = text e origin.first in
      let binder = Core.explicit spelling in
      let domain = eval e ctx (fresh_meta e ctx) in
      let inner = bind e ctx spelling binder domain in
      let body, body_type =
        infer_tree e inner
          (Mixfix.Operator (name, origin, Mixfix.Leaf origin :: arguments))
      in
      ( Head_term
          ( Lam (binder, body),
            VPi
              (binder, domain, { env = ctx.env; body = quote e inner body_type })
          ),
        [] )
  | Mixfix.Operator (name, origin, arguments)
    when local 0 name ctx.names < 0
         &&
         match Scope.find e.scope name with
         | Some { entity = Notation _; _ } -> true
         | _ -> false -> (
      (* A notation from a [syntax] declaration: its target applied to the
         holes in the target's order, with the names in binder holes bound in
         the argument they belong to. *)
      match Scope.find e.scope name with
      | Some { entity = Notation notation; _ } ->
          let holes = Array.of_list arguments in
          let binder index =
            match holes.(index) with
            | Mixfix.Leaf
                ({ form = Parse.Ident | Parse.Underscore; _ } as atom :
                  Parse.expr)
              when atom.first = atom.last ->
                atom
            | tree ->
                fail e (tree_token tree)
                  "this notation binds a variable here: a name is expected"
          in
          ( head_of_entity e ctx origin.first notation.target,
            List.map
              (fun (binders, body) ->
                {
                  arg_visibility = Explicit;
                  arg_name = None;
                  arg_tree = holes.(body);
                  arg_binders = List.map binder binders;
                })
              notation.plan )
      | _ -> raise (Internal "not a notation"))
  | Mixfix.Operator (name, origin, arguments)
  | Mixfix.Section (Mixfix.After, name, origin, arguments) ->
      (* With the last operand missing, [(e ∙_)], this is the operator applied
         to the operands that are there. *)
      ( head_of_name e ctx origin.first name,
        List.map
          (fun tree ->
            {
              arg_visibility = Explicit;
              arg_name = None;
              arg_tree = tree;
              arg_binders = [];
            })
          arguments )

(* An argument in which a notation binds names: a function of them. *)
and check_argument e ctx (argument : argument) expected =
  let rec bound ctx (binders : Parse.expr list) expected =
    match binders with
    | [] -> check_tree e ctx argument.arg_tree expected
    | atom :: rest -> (
        let spelling = text e atom.first in
        match Core.force e.core expected with
        | VPi (binder, domain, closure) when binder.visibility = Explicit ->
            let binder = { binder with name = spelling } in
            let inner =
              bind e ctx (if spelling = "_" then "" else spelling) binder domain
            in
            Lam
              ( binder,
                bound inner rest
                  (Core.instantiate e.core closure (VRigid (ctx.level, []))) )
        | _ ->
            fail e atom.first
              "this notation binds a variable where no function is expected")
  in
  bound ctx argument.arg_binders expected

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
            ignore (check_argument e ctx argument domain);
            e.erasing <- e.erasing - 1;
            apply_arguments e ctx token
              (App (term, Def Core.erased))
              (Core.instantiate e.core closure (VDef (Core.erased, [])))
              rest)
          else if matches then
            let value = check_argument e ctx argument domain in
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
      | VFlex _
        when argument.arg_visibility = Explicit
             && refine_to_function e ctx argument_token (Core.explicit "_")
                  type_ ->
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
      | VPi (binder, domain, closure)
        when match tree with
             | Mixfix.Section (Mixfix.Before, _, _, _) -> true
             | _ -> false -> (
          (* The expected type gives the type of the missing operand, and
             its result type chooses between overloaded constructors. *)
          match tree with
          | Mixfix.Section (_, name, origin, arguments) ->
              let spelling = text e origin.first in
              let binder = { binder with name = spelling } in
              let inner = bind e ctx spelling binder domain in
              Lam
                ( binder,
                  check_tree e inner
                    (Mixfix.Operator
                       (name, origin, Mixfix.Leaf origin :: arguments))
                    (Core.instantiate e.core closure (VRigid (ctx.level, [])))
                )
          | _ -> raise (Internal "not a section"))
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
