open Test_support
open Typing

let identity_type visibility universe =
  Pi (visibility, Sort universe, Pi (Explicit, Var 0, Var 1))

let identity visibility = Lam (visibility, Lam (Explicit, Var 0))

let rejects expected exercise =
  raises ~expected:"typing rejection"
    ~matches:(function
      | Error actual | Constructor_error (_, actual) -> actual = expected
      | _ -> false)
    exercise

let explicit_and_implicit_dependent_identity_check () =
  List.iter
    (fun visibility ->
      let typing = create () in
      check typing ~type_:(identity_type visibility 0) (identity visibility);
      equal_int ~expected:0 (globals typing))
    [ Explicit; Implicit ]

let universe_hierarchy_cannot_collapse () =
  let typing = create () in
  require (infer typing (Sort 0) = Sort 1) "Set did not inhabit Set1";
  check typing ~type_:(Sort 1) (Sort 0);
  rejects Type_mismatch (fun () -> check typing ~type_:(Sort 0) (Sort 0));
  rejects Type_mismatch (fun () -> check typing ~type_:(Sort 2) (Sort 0));
  List.iter
    (fun level ->
      rejects Invalid_universe (fun () -> ignore (infer typing (Sort level))))
    [ -1; 1024; max_int ]

let dependent_results_use_the_bound_type () =
  let typing = create () in
  rejects Type_mismatch (fun () ->
      check typing ~type_:(identity_type Explicit 0)
        (Lam (Explicit, Lam (Explicit, Sort 0))));
  rejects (Unbound_variable 0) (fun () -> ignore (infer typing (Var 0)))

let beta_conversion_checks_types_without_text_round_trips () =
  let typing = create () in
  let family =
    define typing
      ~type_:(Pi (Explicit, Sort 1, Sort 1))
      ~body:(Lam (Explicit, Var 0))
  in
  let beta_type = App (Explicit, Global family, Sort 0) in
  let function_type = Pi (Explicit, beta_type, Sort 0) in
  let body = Lam (Explicit, Var 0) in
  check typing ~type_:function_type body;
  require
    (normalize typing ~type_:function_type body = body)
    "normalization changed identity"

let application_instantiates_dependent_codomain () =
  let typing = create () in
  let id =
    define typing ~type_:(identity_type Explicit 1) ~body:(identity Explicit)
  in
  let applied = App (Explicit, Global id, Sort 0) in
  let expected = Pi (Explicit, Sort 0, Sort 0) in
  require
    (infer typing applied = expected)
    "application lost the dependent substitution";
  require
    (normalize typing ~type_:expected applied = Lam (Explicit, Var 0))
    "beta reduction failed"

let unchecked_or_recursive_globals_never_publish () =
  let typing = create () in
  rejects (Unknown_global 0) (fun () ->
      ignore (define typing ~type_:(Sort 1) ~body:(Global 0)));
  equal_int ~expected:0 (globals typing);
  rejects Type_mismatch (fun () ->
      ignore (define typing ~type_:(Sort 0) ~body:(Sort 0)));
  equal_int ~expected:0 (globals typing);
  let id =
    define typing ~type_:(identity_type Explicit 0) ~body:(identity Explicit)
  in
  equal_int ~expected:0 id;
  equal_int ~expected:1 (globals typing);
  require
    (global_type typing id = identity_type Explicit 0)
    "global type changed";
  require (definition typing id = identity Explicit) "published body changed"

let visibility_is_part_of_typing () =
  let typing = create () in
  rejects Visibility_mismatch (fun () ->
      check typing ~type_:(identity_type Implicit 0) (identity Explicit));
  let id =
    define typing ~type_:(identity_type Implicit 1) ~body:(identity Implicit)
  in
  rejects Visibility_mismatch (fun () ->
      ignore (infer typing (App (Explicit, Global id, Sort 0))))

let resource_refusal_never_publishes_a_definition () =
  let exhausted expected exercise =
    raises ~expected:"typing resource exhaustion"
      ~matches:(function
        | Resource_exhausted actual -> actual = expected | _ -> false)
      exercise
  in
  let typing = create ~max_steps:0 () in
  exhausted Steps (fun () ->
      ignore (define typing ~type_:(Sort 1) ~body:(Sort 0)));
  equal_int ~expected:0 (globals typing);
  let typing = create ~max_depth:1 () in
  exhausted Depth (fun () ->
      check typing ~type_:(identity_type Explicit 0) (identity Explicit));
  let typing = create ~max_globals:0 () in
  exhausted Globals (fun () ->
      ignore (define typing ~type_:(Sort 1) ~body:(Sort 0)));
  invalid_argument (fun () -> ignore (create ~max_steps:(-1) ()))

let expected_type_cursors_share_checked_semantics () =
  let typing = create () in
  let root = prepare typing (identity_type Implicit 0) in
  require (visibility root = Some Implicit) "implicit head was lost";
  let opened = enter root in
  require (visibility opened = Some Explicit) "dependent codomain did not open";
  invalid_argument (fun () ->
      ignore (define_prepared opened ~body:(identity Explicit)));
  equal_int ~expected:0 (globals typing);
  ignore (define_prepared root ~body:(identity Implicit));
  equal_int ~expected:1 (globals typing)

let open_candidates_use_the_typed_context_and_shared_budget () =
  let expected =
    prepare (create ()) (identity_type Explicit 0) |> enter |> enter
  in
  equal_int ~expected:2 (locals expected);
  require (accepts expected (Var 0)) "the local inhabitant was refused";
  require
    (not (accepts expected (Var 1)))
    "a type was mistaken for its inhabitant";
  let expected = prepare (create ~max_steps:8 ()) (Sort 0) in
  raises ~expected:"shared typing fuel exhaustion"
    ~matches:(function Resource_exhausted Steps -> true | _ -> false)
    (fun () ->
      for _ = 1 to 100 do
        ignore (accepts expected (Var 0))
      done)

let natural typing =
  match
    define_data typing ~level:0 ~constructors:(fun data ->
        [ Global data; Pi (Explicit, Global data, Global data) ])
  with
  | data, [ zero; successor ] -> (data, zero, successor)
  | _ -> fail "natural datatype registration changed constructor order"

let datatypes_and_constructors_have_checked_opaque_types () =
  let typing = create () in
  let data, zero, successor = natural typing in
  equal_int ~expected:0 (datatype_level typing data);
  require
    (constructors typing data = [ zero; successor ])
    "constructor order changed";
  let constructor = constructor typing successor in
  equal_int ~expected:data constructor.#datatype;
  equal_int ~expected:1 constructor.#ordinal;
  equal_int ~expected:1 constructor.#fields;
  let argument = field typing ~constructor:successor 0 in
  require
    (argument.#recursive && argument.#visibility = Explicit)
    "recursive field metadata changed";
  invalid_argument (fun () ->
      let _ = field typing ~constructor:successor 1 in
      ());
  require (infer typing (Global data) = Sort 0) "datatype universe changed";
  require
    (infer typing (Global zero) = Global data)
    "constructor result changed";
  let one = App (Explicit, Global successor, Global zero) in
  check typing ~type_:(Global data) one;
  require
    (normalize typing ~type_:(Global data) one = one)
    "constructor value unfolded";
  rejects Opaque_global (fun () -> ignore (definition typing data));
  equal_int ~expected:3 (globals typing)

let invalid_datatype_declarations_rollback_every_new_binding () =
  let typing = create () in
  let before = define typing ~type_:(Sort 1) ~body:(Sort 0) in
  rejects Constructor_result (fun () ->
      ignore
        (define_data typing ~level:1 ~constructors:(fun data ->
             [ Global data; Sort 0 ])));
  equal_int ~expected:1 (globals typing);
  require
    (definition typing before = Sort 0)
    "rollback damaged an earlier global";
  rejects (Unknown_global 1) (fun () -> ignore (infer typing (Global 1)));
  let data, _, _ = natural typing in
  equal_int ~expected:1 data

let constructor_universes_and_negative_fields_are_rejected () =
  let typing = create () in
  rejects Constructor_universe (fun () ->
      ignore
        (define_data typing ~level:0 ~constructors:(fun data ->
             [ Pi (Explicit, Sort 0, Global data) ])));
  rejects Recursive_field (fun () ->
      ignore
        (define_data typing ~level:0 ~constructors:(fun data ->
             [
               Pi
                 (Explicit, Pi (Explicit, Global data, Global data), Global data);
             ])));
  let alias =
    define typing
      ~type_:(Pi (Explicit, Sort 0, Sort 0))
      ~body:(Lam (Explicit, Pi (Explicit, Var 0, Var 1)))
  in
  rejects Recursive_field (fun () ->
      ignore
        (define_data typing ~level:0 ~constructors:(fun data ->
             [
               Pi
                 ( Explicit,
                   App (Explicit, Global alias, Global data),
                   Global data );
             ])));
  equal_int ~expected:1 (globals typing)

let dependent_constructor_fields_and_empty_types_are_valid () =
  let typing = create () in
  let empty, constructors =
    define_data typing ~level:0 ~constructors:(fun _ -> [])
  in
  require (constructors = []) "empty datatype acquired an inhabitant";
  let packed, constructors =
    define_data typing ~level:1 ~constructors:(fun data ->
        [ Pi (Explicit, Sort 0, Pi (Explicit, Var 0, Global data)) ])
  in
  let constructor = List.hd constructors in
  let nat, zero, _ = natural typing in
  let value =
    App (Explicit, App (Explicit, Global constructor, Global nat), Global zero)
  in
  check typing ~type_:(Global packed) value;
  rejects Type_mismatch (fun () -> check typing ~type_:(Global empty) value)

let provisional_datatypes_cannot_escape_through_expected_cursors () =
  let typing = create () in
  invalid_argument (fun () ->
      ignore
        (define_data typing ~level:0 ~constructors:(fun data ->
             ignore (prepare typing (Pi (Explicit, Global data, Global data)));
             [])));
  equal_int ~expected:0 (globals typing);
  let _, _, _ = natural typing in
  equal_int ~expected:3 (globals typing)

let datatype_quotas_and_callback_failures_are_atomic () =
  let typing = create ~max_globals:2 () in
  raises ~expected:"datatype global budget"
    ~matches:(function Resource_exhausted Globals -> true | _ -> false)
    (fun () -> ignore (natural typing));
  equal_int ~expected:0 (globals typing);
  let typing = create () in
  raises ~expected:"constructor budget"
    ~matches:(function Resource_exhausted Constructors -> true | _ -> false)
    (fun () ->
      ignore
        (define_data typing ~level:0 ~constructors:(fun data ->
             List.init 1025 (fun _ -> Global data))));
  equal_int ~expected:0 (globals typing);
  raises ~expected:"callback failure"
    ~matches:(function
      | Failure message -> message = "expected failure" | _ -> false)
    (fun () ->
      ignore
        (define_data typing ~level:0 ~constructors:(fun _ ->
             failwith "expected failure")));
  equal_int ~expected:0 (globals typing)

let eliminate ?(universe = 0) datatype motive branches scrutinee =
  Elim { datatype; universe; motive; branches; scrutinee }

let induction_reduces_through_recursive_hypotheses () =
  let typing = create () in
  let nat, zero, successor = natural typing in
  let motive = Lam (Explicit, Global nat) in
  let step =
    Lam (Explicit, Lam (Explicit, App (Explicit, Global successor, Var 0)))
  in
  let body =
    Lam (Explicit, eliminate nat motive [ Global zero; step ] (Var 0))
  in
  let fold =
    define typing ~type_:(Pi (Explicit, Global nat, Global nat)) ~body
  in
  let current = ref (Global zero) in
  for _ = 0 to 12 do
    let result = App (Explicit, Global fold, !current) in
    require
      (normalize typing ~type_:(Global nat) result = !current)
      "induction lost or duplicated a constructor";
    current := App (Explicit, Global successor, !current)
  done

let dependent_elimination_checks_the_selected_result_type () =
  let typing = create () in
  let nat, zero, _ = natural typing in
  let boolean, constructors =
    define_data typing ~level:0 ~constructors:(fun data ->
        [ Global data; Global data ])
  in
  let truth = List.nth constructors 0 in
  let falsehood = List.nth constructors 1 in
  let family_body scrutinee =
    eliminate ~universe:1 boolean
      (Lam (Explicit, Sort 0))
      [ Global nat; Global boolean ]
      scrutinee
  in
  let motive = Lam (Explicit, family_body (Var 0)) in
  let branches = [ Global zero; Global truth ] in
  let on_true = eliminate boolean motive branches (Global truth) in
  let on_false = eliminate boolean motive branches (Global falsehood) in
  require
    (infer typing on_true = Global nat)
    "dependent motive lost the true case";
  require
    (infer typing on_false = Global boolean)
    "dependent motive lost the false case";
  require
    (normalize typing ~type_:(Global nat) on_true = Global zero)
    "wrong true branch";
  require
    (normalize typing ~type_:(Global boolean) on_false = Global truth)
    "wrong false branch";
  rejects Type_mismatch (fun () ->
      check typing ~type_:(Global nat)
        (eliminate boolean motive [ Global zero; Global zero ] (Global truth)));
  let family =
    define typing ~type_:(Pi (Explicit, Global boolean, Sort 0)) ~body:motive
  in
  check typing
    ~type_:(Pi (Explicit, Global boolean, App (Explicit, Global family, Var 0)))
    (Lam (Explicit, eliminate boolean motive branches (Var 0)))

let dependent_constructor_fields_open_without_capture () =
  let typing = create () in
  let packed, constructors =
    define_data typing ~level:1 ~constructors:(fun data ->
        [ Pi (Explicit, Sort 0, Pi (Explicit, Var 0, Global data)) ])
  in
  let nat, zero, _ = natural typing in
  let value =
    App
      ( Explicit,
        App (Explicit, Global (List.hd constructors), Global nat),
        Global zero )
  in
  let projected =
    eliminate ~universe:1 packed
      (Lam (Explicit, Sort 0))
      [ Lam (Explicit, Lam (Explicit, Var 1)) ]
      value
  in
  require
    (normalize typing ~type_:(Sort 0) projected = Global nat)
    "dependent field scope was captured by a later binder"

let empty_elimination_requires_an_empty_scrutinee () =
  let typing = create () in
  let empty, _ = define_data typing ~level:0 ~constructors:(fun _ -> []) in
  let nat, zero, _ = natural typing in
  let motive = Lam (Explicit, Global nat) in
  check typing
    ~type_:(Pi (Explicit, Global empty, Global nat))
    (Lam (Explicit, eliminate empty motive [] (Var 0)));
  rejects Type_mismatch (fun () ->
      check typing ~type_:(Global nat) (eliminate empty motive [] (Global zero)))

let branch_coverage_and_induction_hypotheses_are_mandatory () =
  let typing = create () in
  let nat, zero, _ = natural typing in
  let motive = Lam (Explicit, Global nat) in
  List.iter
    (fun branches ->
      rejects Branch_count (fun () ->
          ignore (infer typing (eliminate nat motive branches (Global zero)))))
    [
      [];
      [ Global zero ];
      [ Global zero; Lam (Explicit, Lam (Explicit, Var 0)); Global zero ];
    ];
  rejects Type_mismatch (fun () ->
      ignore
        (infer typing
           (eliminate nat motive
              [ Global zero; Lam (Explicit, Var 0) ]
              (Global zero))));
  rejects Invalid_universe (fun () ->
      ignore
        (infer typing (eliminate ~universe:(-1) nat motive [] (Global zero))));
  rejects Expected_datatype (fun () ->
      ignore (infer typing (eliminate zero motive [] (Global zero))));
  equal_int ~expected:3 (globals typing)

let unused_induction_hypotheses_do_not_traverse_children () =
  let typing = create () in
  let nat, zero, successor = natural typing in
  let deep = ref (Global zero) in
  for _ = 1 to 60 do
    deep := App (Explicit, Global successor, !deep)
  done;
  let deep = define typing ~type_:(Global nat) ~body:!deep in
  let ignore_child =
    [ Global zero; Lam (Explicit, Lam (Explicit, Global zero)) ]
  in
  let measured scrutinee =
    let before = remaining_steps typing in
    let actual =
      normalize typing ~type_:(Global nat)
        (eliminate nat (Lam (Explicit, Global nat)) ignore_child scrutinee)
    in
    require (actual = Global zero) "unused child changed the result";
    before - remaining_steps typing
  in
  let shallow =
    define typing ~type_:(Global nat)
      ~body:(App (Explicit, Global successor, Global zero))
  in
  equal_int ~expected:(measured (Global shallow)) (measured (Global deep))

let split_motives_keep_outer_type_binders_in_scope () =
  let typing = create () in
  let nat, zero, successor = natural typing in
  let root =
    prepare typing
      (Pi
         ( Explicit,
           Sort 0,
           Pi (Explicit, Global nat, Pi (Explicit, Var 1, Var 2)) ))
  in
  let plan = split (enter root) in
  equal_int ~expected:nat plan.datatype;
  equal_int ~expected:0 plan.universe;
  let branches =
    [ Lam (Explicit, Var 0); Lam (Explicit, Lam (Explicit, Var 0)) ]
  in
  let body =
    Lam
      ( Explicit,
        Lam
          ( Explicit,
            Elim
              {
                datatype = plan.datatype;
                universe = plan.universe;
                motive = plan.motive;
                branches;
                scrutinee = Var 0;
              } ) )
  in
  let function_ = define_prepared root ~body in
  let application =
    App
      ( Explicit,
        App
          ( Explicit,
            App (Explicit, Global function_, Global nat),
            App (Explicit, Global successor, Global zero) ),
        Global zero )
  in
  require
    (normalize typing ~type_:(Global nat) application = Global zero)
    "split motive captured an outer type binder"

let () =
  run "typing"
    [
      case "explicit and implicit dependent identity check"
        explicit_and_implicit_dependent_identity_check;
      case "universes neither collapse nor become cumulative"
        universe_hierarchy_cannot_collapse;
      case "dependent results use the bound type"
        dependent_results_use_the_bound_type;
      case "conversion beta-reduces types in memory"
        beta_conversion_checks_types_without_text_round_trips;
      case "application instantiates dependent codomains"
        application_instantiates_dependent_codomain;
      case "unchecked and recursive globals never publish"
        unchecked_or_recursive_globals_never_publish;
      case "visibility is part of typing" visibility_is_part_of_typing;
      case "resource refusal never publishes a definition"
        resource_refusal_never_publishes_a_definition;
      case "expected-type cursors share checked semantics"
        expected_type_cursors_share_checked_semantics;
      case "open candidates use typed context and shared fuel"
        open_candidates_use_the_typed_context_and_shared_budget;
      case "datatypes and constructors retain checked opaque types"
        datatypes_and_constructors_have_checked_opaque_types;
      case "invalid datatype declarations roll back all new bindings"
        invalid_datatype_declarations_rollback_every_new_binding;
      case "universe overflow and hidden negative fields are rejected"
        constructor_universes_and_negative_fields_are_rejected;
      case "dependent constructor fields and empty datatypes are valid"
        dependent_constructor_fields_and_empty_types_are_valid;
      case "provisional datatypes cannot escape as expected cursors"
        provisional_datatypes_cannot_escape_through_expected_cursors;
      case "datatype quotas and callback failures preserve prior state"
        datatype_quotas_and_callback_failures_are_atomic;
      case "induction reduces through structurally smaller hypotheses"
        induction_reduces_through_recursive_hypotheses;
      case "dependent elimination checks the selected result type"
        dependent_elimination_checks_the_selected_result_type;
      case "dependent fields open without binder capture"
        dependent_constructor_fields_open_without_capture;
      case "empty elimination requires an empty scrutinee"
        empty_elimination_requires_an_empty_scrutinee;
      case "coverage and induction hypotheses are mandatory"
        branch_coverage_and_induction_hypotheses_are_mandatory;
      case "unused induction hypotheses never traverse recursive children"
        unused_induction_hypotheses_do_not_traverse_children;
      case "split motives retain outer type binders"
        split_motives_keep_outer_type_binders_in_scope;
    ]
