open Test_support
open Source_cases

let fixities_decide_how_operators_group () =
  accepts
    {|
infixl 6 _⊕_
infixl 7 _⊗_
_⊕_ : ℕ → ℕ → ℕ
m ⊕ n = m + n
_⊗_ : ℕ → ℕ → ℕ
m ⊗ n = m * n
a : 1 ⊕ 2 ⊗ 3 ≡ 7
a = refl
b : 2 ⊗ 3 ⊕ 1 ≡ 7
b = refl
|};
  (* A fixity declared after its operator, in the same block, applies. *)
  accepts
    {|
_⊕_ : ℕ → ℕ → ℕ
m ⊕ n = m + n
infixr 5 _⊕_
c : (1 ⊕ 2 ⊕ 3) ≡ 6
c = refl
|}

let mixfix_prefix_and_closed_operators_resolve () =
  accepts
    {|
if_then_else_ : {A : Set} → Bool → A → A → A
if true then x else y = x
if false then x else y = y
not_ : Bool → Bool
not true = false
not false = true
⟦_⟧ : Bool → ℕ
⟦ b ⟧ = if b then 1 else 0
a : ⟦ not false ⟧ + ⟦ true ⟧ ≡ 2
a = refl
|}

let a_variable_can_be_an_operator () =
  accepts
    {|
fold : (_∙_ : ℕ → ℕ → ℕ) → ℕ → List ℕ → ℕ
fold _∙_ e [] = e
fold _∙_ e (x ∷ xs) = x ∙ fold _∙_ e xs
six : fold _+_ 0 (1 ∷ 2 ∷ 3 ∷ []) ≡ 6
six = refl
|}

let applications_that_do_not_parse_are_errors () =
  rejects "x : ℕ\nx = 1 +\n" "could not parse this operator application";
  rejects "x : ℕ\nx = + 1\n" "could not parse this operator application";
  (* Non-associative operators do not chain. *)
  rejects "x : Set\nx = 1 ≡ 1 ≡ 1\n" "could not parse this operator application";
  rejects "f : ℕ → ℕ\nf x + y = x\n" "missing type signature"

let subscripts_spell_universe_levels () =
  accepts {|
a : Set₁
a = Set
b : Set₂
b = Set₁
c : Set₁₁
c = Set₁₀
|};
  rejects "a : Set₁\na = Set₁\n" "Set₂ !=< Set₁";
  rejects "a : Setₓ\na = Set\n" "not in scope: Setₓ";
  (* A local name shadows the sort. *)
  accepts "shadow : (Set : Set₁) → Set₁\nshadow Set = Set\n"

let literals_must_fit_a_machine_integer () =
  accepts "x : ℕ\nx = 4611686018427387903\n";
  rejects "x : ℕ\nx = 99999999999999999999999999\n"
    "outside the supported range"

let () =
  run "operators"
    [
      case "fixities decide how operators group"
        fixities_decide_how_operators_group;
      case "mixfix, prefix, and closed operators resolve"
        mixfix_prefix_and_closed_operators_resolve;
      case "a variable can be an operator" a_variable_can_be_an_operator;
      case "applications that do not parse are errors"
        applications_that_do_not_parse_are_errors;
      case "subscripts spell universe levels" subscripts_spell_universe_levels;
      case "literals must fit a machine integer"
        literals_must_fit_a_machine_integer;
    ]
