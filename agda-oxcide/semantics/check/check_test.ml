open Test_support

let check text = Check.run (Source.of_string text)

let fixture name =
  In_channel.with_open_bin
    ("../../../.x/fixtures/owned/" ^ name)
    In_channel.input_all

let definitions name expected =
  match check (fixture name) with
  | Ok result -> equal_int ~expected (Check.declarations result)
  | Error error -> fail error.message

let owned_fixtures_check_in_process () =
  definitions "identity.agda" 2;
  definitions "nat.agda" 6;
  definitions "recursive_nat.agda" 10;
  definitions "sort_shadow.agda" 4

let the_negative_fixture_fails_for_the_oracle_reason () =
  match check (fixture "wrong_type.agda") with
  | Error diagnostic ->
      require (diagnostic.kind = Check.Typing) "wrong diagnostic category";
      equal_string ~expected:"Bool !=< Nat" diagnostic.message
  | Ok _ -> fail "a boolean checked as a natural"

let diagnostics_keep_exact_byte_origins () =
  (match check "-- λ\r\n\t\xff" with
  | Error diagnostic ->
      require (diagnostic.kind = Check.Lexical) "wrong diagnostic category";
      equal_int ~expected:2 diagnostic.line;
      equal_int ~expected:9 diagnostic.column;
      equal_int ~expected:8 diagnostic.start
  | Ok _ -> fail "invalid UTF-8 checked");
  (match check "bad : Set\nbad = Set" with
  | Error diagnostic ->
      require (diagnostic.kind = Check.Typing) "wrong typing category";
      equal_string ~expected:"Set₁ !=< Set" diagnostic.message;
      equal_int ~expected:2 diagnostic.line;
      equal_int ~expected:7 diagnostic.column
  | Ok _ -> fail "type-in-type was accepted");
  match check "x : Set₁\nx = (y" with
  | Error diagnostic ->
      require (diagnostic.kind = Check.Syntax) "wrong syntax category";
      equal_int ~expected:2 diagnostic.line
  | Ok _ -> fail "an unclosed parenthesis parsed"

let syntax_goals_and_resource_failures_are_not_success () =
  List.iter
    (fun text ->
      require (Result.is_error (check text)) "invalid source checked")
    [
      "{-# OPTIONS --safe #-}\npostulate A : Set";
      "x : Set\nx = ?";
      "x : Set\nx = x";
      "x : Set₁";
      "x = do y";
    ];
  match Check.run ~max_steps:0 (Source.of_string "U : Set₁\nU = Set") with
  | Error diagnostic ->
      require (diagnostic.kind = Check.Resource) "budget became a type error"
  | Ok _ -> fail "an exhausted check succeeded"

let suppressed_lexical_messages_do_not_become_clean () =
  let tokens = Lex.scan ~max_diagnostics:0 (Source.of_string "\xff") in
  match Check.lexical_diagnostic tokens with
  | Some diagnostic ->
      require
        (diagnostic.kind = Check.Lexical)
        "suppressed failure changed category"
  | None -> fail "suppressed lexical errors became clean"

let checking_reuses_the_exact_syntax_owner () =
  let tokens =
    Result.get_ok (Check.scan (Source.of_string "U : Set₁\nU = Set"))
  in
  let syntax = Result.get_ok (Check.parse tokens) in
  let checked = Result.get_ok (Check.from_syntax syntax) in
  same syntax (Check.syntax checked);
  same tokens (Parse.tokens (Check.syntax checked));
  equal_int ~expected:1 (Check.declarations checked)

let invalid_constructor_diagnostics_keep_their_source_location () =
  match check "data D : Set where\n  okay : D\n  bad : (D → D) → D\n" with
  | Error diagnostic ->
      require
        (diagnostic.kind = Check.Typing)
        "constructor failure lost its category";
      equal_int ~expected:3 diagnostic.line;
      equal_int ~expected:9 diagnostic.column
  | Ok _ -> fail "negative constructor passed source checking"

let duplicate_and_universe_invalid_datatypes_never_check () =
  List.iter
    (fun text ->
      require (Result.is_error (check text)) "invalid datatype checked")
    [
      "data D : Set where\n  c : Set → D\n";
      "data D : Set where\n  c : D\n  c : D\n";
      "data D : Set where\n  D : D\n";
      "data D : Set where\n  c : D\nc : Set₁\nc = Set\n";
    ];
  require
    (Result.is_ok (check "U : Set₁\nU = Set\ndata D : U where\n  c : D\n"))
    "a checked universe alias was rejected";
  require
    (Result.is_ok (check "data D : Set → Set₁ where\n  c : (A : Set) → D A\n"))
    "an indexed family was rejected"

let imports_resolve_through_the_loader_then_the_library () =
  let load = function
    | "Local" -> Some ("Local.agda", "module Local where\nU : Set₁\nU = Set\n")
    | "Broken" -> Some ("Broken.agda", "module Broken where\nb : Set\nb = Set\n")
    | _ -> None
  in
  let run text = Check.run ~load (Source.of_string text) in
  require
    (Result.is_ok
       (run "open import Local\nopen import Agda.Builtin.Nat\nV : U\nV = Nat\n"))
    "a loaded module and a builtin module did not resolve";
  (match run "open import Broken\n" with
  | Error diagnostic ->
      require (diagnostic.file = Some "Broken.agda") "the failing file was lost";
      (match diagnostic.source with
      | Some source ->
          equal_string ~expected:"module Broken where\nb : Set\nb = Set\n"
            (Source.bytes source)
      | None -> fail "the imported diagnostic lost its source owner");
      equal_int ~expected:3 diagnostic.line
  | Ok _ -> fail "an ill-typed import was accepted");
  match check "open import Local\n" with
  | Error diagnostic ->
      equal_string ~expected:"module not found: Local" diagnostic.message
  | Ok _ -> fail "a module resolved without a loader"

let erasure_is_preserved_before_checking_refuses_it () =
  let text = "variable\n  @0 ℓ : Level\nf : Set\nf = f" in
  let assert_refusal result =
    match result with
    | Error diagnostic ->
        require
          (diagnostic.Check.kind = Check.Typing)
          "erasure became a syntax error";
        equal_string ~expected:"unsupported: erasure checking"
          diagnostic.message;
        diagnostic
    | Ok _ -> fail "an erasure annotation became a checked declaration"
  in
  let tokens = Result.get_ok (Check.scan (Source.of_string text)) in
  let syntax = Result.get_ok (Check.parse tokens) in
  let diagnostic = assert_refusal (Check.from_syntax syntax) in
  equal_int ~expected:2 diagnostic.line;
  equal_int ~expected:3 diagnostic.column;
  let load name =
    if name = "Erased" then
      Some ("Erased.agda", "module Erased where\n  f : (@0 A : Set) → A\n")
    else None
  in
  let imported =
    assert_refusal (Check.run ~load (Source.of_string "open import Erased"))
  in
  require (imported.file = Some "Erased.agda") "erasure lost its import origin";
  equal_int ~expected:2 imported.line;
  match
    check "{-# OPTIONS --erasure #-}\ndata One : Set where\n  unit : One"
  with
  | Error diagnostic ->
      equal_string ~expected:"unsupported: option --erasure" diagnostic.message
  | Ok _ -> fail "the erasure mode was silently ignored"

let fieldless_records_use_eta_at_their_type () =
  let proof declaration type_ =
    "open import Agda.Builtin.Equality\n" ^ declaration ^ "\nproof : " ^ type_
    ^ "\nproof _ _ = refl\n"
  in
  let accept source =
    match check source with
    | Ok _ -> ()
    | Error diagnostic -> fail diagnostic.message
  in
  accept (proof "open import Agda.Builtin.Unit" "(x y : ⊤) → x ≡ y");
  accept
    (proof "record Tag (A : Set) : Set where" "{A : Set} (x y : Tag A) → x ≡ y");
  let reject source =
    match check source with
    | Error diagnostic -> (
        require (diagnostic.kind = Check.Typing) "expected a type error";
        let message = diagnostic.message in
        match String.index_opt message '!' with
        | Some index
          when index + 3 <= String.length message
               && String.sub message index 3 = "!=<" ->
            ()
        | _ -> fail ("expected an equality type mismatch, got " ^ message))
    | Ok _ -> fail "distinct variables compared equal at a non-eta type"
  in
  reject
    (proof "record NoEta : Set where\n  no-eta-equality" "(x y : NoEta) → x ≡ y");
  reject
    (proof "record NoEta : Set where\n  no-eta-equality\n  eta-equality"
       "(x y : NoEta) → x ≡ y");
  reject
    (proof "data Single : Set where\n  one : Single" "(x y : Single) → x ≡ y");
  reject
    (proof "record Box : Set₁ where\n  field value : Set" "(x y : Box) → x ≡ y");
  reject (proof "" "{A : Set} (x y : A) → x ≡ y")

let refutations declaration =
  "open import Agda.Builtin.Equality\n"
  ^ "open import Agda.Builtin.Nat renaming (Nat to ℕ)\n"
  ^ "open import Agda.Builtin.Bool using (Bool)\n"
  ^ "record Hidden (A : Set) : Set where\n" ^ declaration
  ^ {|
data Answer : Set where
  accepted denied : (ℕ → Hidden ℕ) → Answer
|}

let irrelevant_results_are_compared_through_constructor_fields () =
  let source =
    refutations "  field .carrier : A\n"
    ^ {|
proof : (f g : ℕ → Hidden ℕ) → accepted f ≡ accepted g
proof f g = refl
|}
  in
  match check source with
  | Ok _ -> ()
  | Error diagnostic -> fail diagnostic.message

let typed_comparison_preserves_relevant_fields_and_constructor_identity () =
  let reject source =
    match check source with
    | Error diagnostic ->
        require (diagnostic.kind = Check.Typing) "expected a type error";
        require
          (String.contains diagnostic.message '!')
          ("expected a mismatch, got " ^ diagnostic.message)
    | Ok _ -> fail "the two values should differ"
  in
  let proof =
    {|
proof : (f g : ℕ → Hidden ℕ) → accepted f ≡ accepted g
proof f g = refl
|}
  in
  reject (refutations "  field carrier : A\n" ^ proof);
  reject (refutations "  no-eta-equality\n  field .carrier : A\n" ^ proof);
  reject
    (refutations "  field .carrier : A\n"
    ^ {|
proof : (f g : ℕ → Hidden ℕ) → accepted f ≡ denied g
proof f g = refl
|}
    );
  reject
    (refutations "  field .carrier : A\n"
    ^ {|
proof : (f : ℕ → Hidden ℕ) (g : Bool → Hidden ℕ) → accepted f ≡ accepted g
proof f g = refl
|}
    )

let () =
  describe "check"
    [
      it "should ensure that owned fixtures check in process"
        owned_fixtures_check_in_process;
      it "should ensure that the negative fixture fails for the oracle's reason"
        the_negative_fixture_fails_for_the_oracle_reason;
      it "should ensure that diagnostics retain byte origins"
        diagnostics_keep_exact_byte_origins;
      it "should ensure that syntax, goals, and budgets never become success"
        syntax_goals_and_resource_failures_are_not_success;
      it "should ensure that suppressed lexical messages do not become clean"
        suppressed_lexical_messages_do_not_become_clean;
      it "should ensure that checking reuses the exact syntax owner"
        checking_reuses_the_exact_syntax_owner;
      it "should ensure that invalid constructors retain exact source locations"
        invalid_constructor_diagnostics_keep_their_source_location;
      it
        "should ensure that duplicate and universe-invalid datatypes never \
         check"
        duplicate_and_universe_invalid_datatypes_never_check;
      it
        "should ensure that imports resolve through the loader, then the \
         library"
        imports_resolve_through_the_loader_then_the_library;
      it "should keep erasure available to syntax consumers and refuse checking"
        erasure_is_preserved_before_checking_refuses_it;
      it "should require an eligible record type for unit eta"
        fieldless_records_use_eta_at_their_type;
      it
        "should compare functions into irrelevant records at constructor fields"
        irrelevant_results_are_compared_through_constructor_fields;
      it
        "should preserve Pi domains, relevant fields, no-eta, and constructor \
         identity"
        typed_comparison_preserves_relevant_fields_and_constructor_identity;
    ]
