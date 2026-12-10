open Test_support
open Source_cases

let parameters_and_indices_are_distinguished () =
  accepts
    {|
data Vec (A : Set) : ℕ → Set where
  [] : Vec A zero
  _∷ᵛ_ : ∀ {n} → A → Vec A n → Vec A (suc n)
data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n
two : suc zero ≤ suc (suc zero)
two = s≤s z≤n
|};
  rejects {|
data Vec (A : Set) : ℕ → Set where
  [] : Vec ℕ zero
|}
    "declared parameters"

let constructor_indices_become_hidden_fields () =
  accepts
    {|
private
  variable
    n : ℕ

data Bounded : ℕ → Set where
  first : Bounded (suc n)
  next : Bounded n → Bounded (suc n)

value : Bounded n → ℕ
value first = 0
value (next i) = suc (value i)

two : Bounded 3
two = next (next first)

explicit-index : value (next (first {n = 0})) ≡ 1
explicit-index = refl

recursive-value : value two ≡ 2
recursive-value = refl

data Fixed (n : ℕ) : ℕ → Set where
  same : Fixed n n

fixed : (k : ℕ) → Fixed k k
fixed k = same
|}

let generalized_constructors_must_pass_the_same_checks () =
  rejects {|
variable n : ℕ
data Bad (m : ℕ) : ℕ → Set where
  pack : Bad n 0
|}
    "declared parameters";
  rejects {|
variable T : Set
data Small : Set where
  pack : T → Small
|}
    "does not fit in the universe of its datatype";
  rejects
    {|
variable n : ℕ
data Other : ℕ → Set where
data Bad : ℕ → Set where
  pack : Other n
|}
    "a constructor must build Bad, not"

let a_constructor_must_build_its_datatype () =
  rejects "data D : Set where\n  c : ℕ\n" "a constructor must build D, not";
  rejects "data D : Set where\n  c : D → ℕ\n" "a constructor must build D, not";
  rejects "data D : Set where\n  c : D\n  c : D\n" "duplicate constructor c";
  rejects "data D : Set where\n  c = 0\n" "only constructor signatures"

let a_datatype_lives_in_a_sort () =
  rejects "data D : ℕ where\n  c : D\n" "is not a sort";
  rejects "data D : ℕ → ℕ where\n" "is not a sort";
  accepts "data D : Set₁ where\n  c : Set → D\n";
  accepts
    {|
open import Agda.Primitive using (Level; _⊔_)
data Σ {a b} (A : Set a) (B : A → Set b) : Set (a ⊔ b) where
  _,_ : (x : A) → B x → Σ A B
|}

let constructors_must_fit_the_datatype's_universe () =
  rejects "data D : Set where\n  c : Set → D\n"
    "does not fit in the universe of its datatype";
  rejects
    {|
open import Agda.Primitive using (Level; lsuc)
data D {a} (A : Set a) : Set a where
  c : Set a → D A
|}
    "does not fit in the universe of its datatype";
  (* A parameter is not stored, so its own level does not count. *)
  accepts "data D (A : Set₁) : Set where\n  c : D A\n"

let a_signature_can_precede_the_constructors () =
  accepts
    {|
data Tree : Set
data Forest : Set
data Tree where
  node : Forest → Tree
data Forest where
  nil : Forest
  cons : Tree → Forest → Forest
size : Tree → ℕ
sizes : Forest → ℕ
size (node f) = suc (sizes f)
sizes nil = 0
sizes (cons t f) = size t + sizes f
|};
  rejects "data D where\n  c : D\n" "the datatype D has no signature";
  rejects "data D : Set\nx : ℕ\nx = 0\n" "missing definition of D";
  rejects {|
data D (A : Set) : Set
data D A B where
  c : D A
|}
    "too many parameters"

let an_empty_datatype_has_no_constructors () =
  accepts {|
data Empty : Set where
absurd : {A : Set} → Empty → A
absurd ()
|}

let () =
  describe "datatypes"
    [
      it "should ensure that parameters and indices are distinguished"
        parameters_and_indices_are_distinguished;
      it "should make generalized indices hidden constructor fields"
        constructor_indices_become_hidden_fields;
      it "should check the target, parameters, and sort after generalization"
        generalized_constructors_must_pass_the_same_checks;
      it "should ensure that a constructor must build its datatype"
        a_constructor_must_build_its_datatype;
      it "should ensure that a datatype lives in a sort"
        a_datatype_lives_in_a_sort;
      it "should ensure that constructors must fit the datatype's universe"
        constructors_must_fit_the_datatype's_universe;
      it "should ensure that a signature can precede the constructors"
        a_signature_can_precede_the_constructors;
      it "should ensure that an empty datatype has no constructors"
        an_empty_datatype_has_no_constructors;
    ]
