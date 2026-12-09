open Test_support

let check text =
  text |> Source.of_string |> Lexer.scan |> Surface.parse |> Elaborator.check

let rejected text =
  raises ~expected:"elaboration rejection"
    ~matches:(function Elaborator.Error _ -> true | _ -> false)
    (fun () -> ignore (check text))

let explicit_and_implicit_identity_use_the_same_typing () =
  let checked =
    check
      "module identity where\n\
       identity : {A : Set} → A → A\n\
       identity value = value\n\
       dependent-identity : (A : Set) → A → A\n\
       dependent-identity A value = value\n"
  in
  equal_int ~expected:2 (Elaborator.declarations checked)

let definitions_can_reference_checked_globals () =
  let checked =
    check
      "id : (A : Set) → A → A\n\
       id A x = x\n\
       copy : (A : Set) → A → A\n\
       copy = id\n"
  in
  equal_int ~expected:2 (Elaborator.declarations checked)

let named_implicit_parameters_bind_the_source_name () =
  let checked = check "id : {A : Set} → A → A\nid {A} = λ x → x\n" in
  equal_int ~expected:1 (Elaborator.declarations checked)

let failures_are_not_checked_modules () =
  List.iter rejected
    [
      "bad : Set\nbad = Set";
      "bad : Set₁\nbad = ?";
      "bad : Set₁\nbad = bad";
      "bad : Set₁\nbad = missing";
      "id : (A : Set) → A → A\nid A x = A";
      "U : Set₁\nU = Set\nU : Set₁\nU = Set";
    ]

let naturals = "data Nat : Set where\n  zero : Nat\n  suc : Nat → Nat\n"

let numeral zero successor count =
  let value = ref (Typing.Global zero) in
  for _ = 1 to count do
    value := Typing.App (Typing.Explicit, Typing.Global successor, !value)
  done;
  !value

let recursive_clauses_compute_addition_in_constructor_order () =
  let checked =
    check
      (naturals
     ^ "add : Nat → Nat → Nat\nadd (suc n) m = suc (add n m)\nadd zero m = m\n"
      )
  in
  let typing = Elaborator.typing checked in
  let constructors = Typing.constructors typing 0 in
  let zero = List.nth constructors 0 in
  let successor = List.nth constructors 1 in
  let add = Typing.globals typing - 1 in
  for left = 0 to 7 do
    for right = 0 to 7 do
      let application =
        Typing.App
          ( Typing.Explicit,
            Typing.App
              (Typing.Explicit, Typing.Global add, numeral zero successor left),
            numeral zero successor right )
      in
      require
        (Typing.normalize typing ~type_:(Typing.Global 0) application
        = numeral zero successor (left + right))
        "compiled constructor clauses computed an incorrect sum"
    done
  done

let recursive_calls_may_change_later_arguments () =
  let checked =
    check
      (naturals
     ^ "add : Nat → Nat → Nat\n\
        add zero m = m\n\
        add (suc n) m = add n (suc m)\n\
        two : Nat\n\
        two = add (suc zero) (suc zero)\n")
  in
  let typing = Elaborator.typing checked in
  let result =
    Typing.normalize typing ~type_:(Typing.Global 0)
      (Typing.Global (Typing.globals typing - 1))
  in
  require
    (result = numeral 1 2 2)
    "a later argument was captured or recursion state leaked"

let dependent_motives_and_polymorphic_recursive_results_check () =
  let checked =
    check
      (naturals
     ^ "family : Nat → Set\n\
        family zero = Nat\n\
        family (suc n) = family n\n\
        identity : Nat → (A : Set) → A → A\n\
        identity zero A x = x\n\
        identity (suc n) A x = identity n A x\n")
  in
  let typing = Elaborator.typing checked in
  let family = 3 in
  let identity = 4 in
  let three = numeral 1 2 3 in
  require
    (Typing.normalize typing ~type_:(Typing.Sort 0)
       (Typing.App (Typing.Explicit, Typing.Global family, three))
    = Typing.Global 0)
    "recursive type family did not normalize";
  let application =
    Typing.App
      ( Typing.Explicit,
        Typing.App
          ( Typing.Explicit,
            Typing.App (Typing.Explicit, Typing.Global identity, three),
            Typing.Global 0 ),
        Typing.Global 1 )
  in
  require
    (Typing.normalize typing ~type_:(Typing.Global 0) application
    = Typing.Global 1)
    "polymorphic recursive result lost its type binder"

let coverage_linearity_and_decrease_are_required () =
  List.iter
    (fun definitions -> rejected (naturals ^ definitions))
    [
      "f : Nat → Nat\nf zero = zero\n";
      "f : Nat → Nat\nf zero = zero\nf zero = zero\nf (suc n) = n\n";
      "f : Nat → Nat\nf zero = zero\nf (suc n) = f (suc n)\n";
      "f : Nat → Nat\nf zero = f zero\nf (suc n) = n\n";
      "f : Nat → Nat → Nat\nf zero m = m\nf (suc n) m = f m n\n";
      "f : Nat → Nat → Nat\nf zero m = m\nf (suc n) n = n\n";
      "f : Nat → Nat\nf zero = zero\nf (suc (suc n)) = n\n";
      "f : Nat → Nat → Nat\nf n zero = n\n";
    ];
  rejected "f : (A : Set) → A → A → A\nf A x x = x\n";
  ignore (check "f : (A : Set) → A → A → A\nf A x = λ x → x\n")

let local_sort_spellings_resolve_before_default_universes () =
  let checked =
    check
      "data Big : Set₁ where\n\
      \  big : Big\n\
       choose : (A : Set₁) → Set₁\n\
       choose Set = Set\n\
       value : choose Big\n\
       value = big\n"
  in
  let typing = Elaborator.typing checked in
  require
    (Typing.normalize typing ~type_:(Typing.Sort 1)
       (Typing.App (Typing.Explicit, Typing.Global 2, Typing.Global 0))
    = Typing.Global 0)
    "a local sort spelling was replaced by the builtin universe";
  rejected
    (naturals
   ^ "data Big : Set₁ where\n\
     \  big : Big\n\
      choose : (A : Set₁) → Set₁\n\
      choose Set = Set\n\
      value : choose Big\n\
      value = Nat\n");
  rejected "Set : Set₁\nSet = Set\n"

let multiple_recursive_fields_use_their_own_hypotheses () =
  let checked =
    check
      "data Tree : Set where\n\
      \  leaf : Tree\n\
      \  node : Tree → Tree → Tree\n\
       mirror : Tree → Tree\n\
       mirror leaf = leaf\n\
       mirror (node left right) = node (mirror right) (mirror left)\n"
  in
  let typing = Elaborator.typing checked in
  let leaf = Typing.Global 1 in
  let node left right =
    Typing.App
      ( Typing.Explicit,
        Typing.App (Typing.Explicit, Typing.Global 2, left),
        right )
  in
  let input = node leaf (node leaf leaf) in
  let expected = node (node leaf leaf) leaf in
  require
    (Typing.normalize typing ~type_:(Typing.Global 0)
       (Typing.App (Typing.Explicit, Typing.Global 3, input))
    = expected)
    "one recursive field captured another field's hypothesis"

let () =
  run "elaborator"
    [
      case "explicit and implicit identity use one typing"
        explicit_and_implicit_identity_use_the_same_typing;
      case "definitions reference only checked globals"
        definitions_can_reference_checked_globals;
      case "named hidden parameters bind source names"
        named_implicit_parameters_bind_the_source_name;
      case "goals, bad types, recursion, and unknown names fail"
        failures_are_not_checked_modules;
      case "recursive clauses compute sums in constructor order"
        recursive_clauses_compute_addition_in_constructor_order;
      case "recursive calls may change later arguments"
        recursive_calls_may_change_later_arguments;
      case "dependent motives and polymorphic recursive results check"
        dependent_motives_and_polymorphic_recursive_results_check;
      case "coverage, linearity, and structural decrease are mandatory"
        coverage_linearity_and_decrease_are_required;
      case "sort spellings respect local scope before builtin meanings"
        local_sort_spellings_resolve_before_default_universes;
      case "multiple recursive fields use their own hypotheses"
        multiple_recursive_fields_use_their_own_hypotheses;
    ]
