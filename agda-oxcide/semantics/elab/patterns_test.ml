open Test_support
open Source_cases

let vec =
  {|
data Vec (A : Set) : ℕ → Set where
  [] : Vec A zero
  _∷ᵛ_ : ∀ {n} → A → Vec A n → Vec A (suc n)
|}

let hidden_fields_get_wildcards_or_names () =
  accepts
    (vec
   ^ {|
head : ∀ {A n} → Vec A (suc n) → A
head (x ∷ᵛ xs) = x
length : ∀ {A n} → Vec A n → ℕ
length [] = 0
length (_∷ᵛ_ {n} x xs) = suc n
length′ : ∀ {A n} → Vec A n → ℕ
length′ [] = 0
length′ (_∷ᵛ_ {n = k} x xs) = suc k
|}
    );
  rejects
    (vec ^ "f : ∀ {A n} → Vec A n → ℕ\nf (_∷ᵛ_ {m = k} x xs) = k\nf [] = 0\n")
    "unexpected hidden pattern"

let constructor_patterns_take_exactly_their_fields () =
  rejects "f : ℕ → ℕ\nf (suc n m) = n\nf zero = 0\n" "too many arguments";
  rejects "f : ℕ → ℕ\nf (suc) = 0\nf zero = 0\n" "too few arguments";
  rejects "f : ℕ → ℕ\nf (n m) = n\n" "only a constructor can be applied";
  (* A name that is not a constructor is a variable. *)
  accepts "f : ℕ → ℕ\nf anything = anything\n"

let hidden_arguments_of_a_function_can_be_matched () =
  accepts
    {|
f : {n : ℕ} → ℕ
f {zero} = 0
f {suc n} = n
a : f {3} ≡ 2
a = refl
g : {m n : ℕ} → ℕ
g {n = k} = k
b : g {1} {2} ≡ 2
b = refl
|};
  rejects "f : ℕ → ℕ\nf {n} = n\n" "unexpected hidden argument pattern"

let literals_as_and_wildcards_are_patterns () =
  accepts
    {|
f : ℕ → ℕ
f 0 = 10
f 1 = 11
f (suc (suc n)) = n
a : f 0 + f 1 + f 5 ≡ 24
a = refl
dup : List ℕ → List ℕ
dup [] = []
dup whole@(x ∷ _) = x ∷ whole
b : dup (1 ∷ 2 ∷ []) ≡ 1 ∷ 1 ∷ 2 ∷ []
b = refl
|};
  rejects "f : ℕ → ℕ → ℕ\nf n n = n\n" "repeated pattern variable"

let clause_heads_must_name_the_function () =
  rejects "f : ℕ → ℕ\nf n = n\ng n = n\n" "missing type signature for g";
  rejects "f : ℕ → ℕ\n... | zero = 0\n" "ellipsis";
  rejects "x : ℕ\nx = 0\ndata D : Set where\n  c : D\nf : D → ℕ\nf M.c = 0\n"
    "must be a constructor"

let () =
  describe "patterns"
    [
      it "should ensure that hidden fields get wildcards or names"
        hidden_fields_get_wildcards_or_names;
      it "should ensure that constructor patterns take exactly their fields"
        constructor_patterns_take_exactly_their_fields;
      it "should ensure that hidden arguments of a function can be matched"
        hidden_arguments_of_a_function_can_be_matched;
      it "should ensure that literals, as-patterns, and wildcards are patterns"
        literals_as_and_wildcards_are_patterns;
      it "should ensure that clause heads must name the function"
        clause_heads_must_name_the_function;
    ]
