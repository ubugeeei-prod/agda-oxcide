open Test_support
open Source_cases

let universe_levels_follow_from_the_types_of_solutions () =
  accepts
    {|
open import Agda.Primitive using (Level; lsuc; _⊔_)
id : ∀ {a} {A : Set a} → A → A
id x = x
a : ℕ
a = id 1
b : Set₁
b = id Set
c : Set₂
c = id (id Set₁)
pair : ∀ {a b} (A : Set a) (B : Set b) → Set (a ⊔ b)
pair A B = A → B
d : Set₁
d = pair ℕ Set
|}

let a_function_type_takes_the_level_of_both_sides () =
  accepts {|
a : Set₁
a = Set → ℕ
b : Set₁
b = ℕ → Set
c : Set
c = ℕ → ℕ
|};
  rejects "a : Set\na = Set → ℕ\n" "Set₁ !=< Set";
  (* The level is known only after the quantified variable's type is. *)
  accepts "same : ∀ (x y : ℕ) → Set\nsame x y = x ≡ y\n";
  accepts "eq : Set\neq = ∀ n → n + 0 ≡ n\n"

let unsolved_metavariables_are_reported_where_they_arose () =
  rejects "u : Set₁\nu = _\n" "unsolved metavariable";
  rejects
    {|
const : {A B : Set} → A → B → A
const x _ = x
bad : ℕ
bad = const 0 _
|}
    "unsolved metavariable";
  rejects "f : {A : Set} → ℕ\nf = 0\nn : ℕ\nn = f\n" "unsolved metavariable";
  (* The variable's type is never determined. *)
  rejects "f : ∀ x → ℕ\nf x = 0\n" "unsolved metavariable"

let clauses_may_determine_what_a_signature_left_open () =
  accepts "double : ∀ n → ℕ\ndouble n = n + n\n";
  accepts
    {|
apply : ∀ {A : Set} (f : _) → A → ℕ
apply {A} f x = f x
  where
  check : A → ℕ
  check = f
|};
  (* A postulate has no clauses to do so. *)
  rejects "postulate\n  p : ∀ x → ℕ\n" "unsolved metavariable"

let an_unknown_function_type_is_refined_in_scope () =
  accepts
    {|
compose : ∀ {A B C : Set} → (B → C) → (A → B) → A → C
compose f g = λ x → f (g x)
twice : ℕ → ℕ
twice = compose suc suc
|};
  accepts
    {|
flip : ∀ {A B : Set} {C : A → B → Set} →
       ((x : A) (y : B) → C x y) → ((y : B) (x : A) → C x y)
flip f = λ y x → f x y
app : ∀ {A : Set} {B : A → Set} → ((x : A) → B x) → ((x : A) → B x)
app f x = f x
pipe : ∀ {A : Set} {B : A → Set} → (a : A) → (∀ a → B a) → B a
pipe = flip app
|};
  (* A family that is never given a type stays unsolved instead of looping. *)
  rejects "f : ∀ {A : Set} {B} (a : A) (b : B a) → A\nf a b = a\n"
    "unsolved metavariable"

let () =
  run "metas"
    [
      case "universe levels follow from the types of solutions"
        universe_levels_follow_from_the_types_of_solutions;
      case "a function type takes the level of both sides"
        a_function_type_takes_the_level_of_both_sides;
      case "unsolved metavariables are reported where they arose"
        unsolved_metavariables_are_reported_where_they_arose;
      case "clauses may determine what a signature left open"
        clauses_may_determine_what_a_signature_left_open;
      case "an unknown function type is refined in scope"
        an_unknown_function_type_is_refined_in_scope;
    ]
