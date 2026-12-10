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
