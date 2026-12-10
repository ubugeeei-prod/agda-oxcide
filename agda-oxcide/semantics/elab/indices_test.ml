open Test_support
open Source_cases

let injectivity_peels_equal_constructors () =
  accepts
    {|
suc-injective : ∀ {m n} → suc m ≡ suc n → m ≡ n
suc-injective refl = refl
∷-injective : ∀ {x y : ℕ} {xs ys} → x ∷ xs ≡ y ∷ ys → xs ≡ ys
∷-injective refl = refl
deep : ∀ {m n} → suc (suc m) ≡ suc (suc n) → m ≡ n
deep refl = refl
|}

let conflict_and_cycle_rule_a_case_out () =
  accepts
    {|
zero≢suc : ∀ {n} → zero ≡ suc n → ⊥
zero≢suc ()
suc≢zero : ∀ {n} → suc n ≡ zero → ⊥
suc≢zero ()
[]≢∷ : ∀ {x : ℕ} {xs} → [] ≡ x ∷ xs → ⊥
[]≢∷ ()
n≢suc-n : ∀ n → n ≡ suc n → ⊥
n≢suc-n n ()
literal : 2 ≡ 3 → ⊥
literal ()
|};
  rejects "f : ∀ n → n ≡ n → ⊥\nf n ()\n" "not absurd";
  rejects "f : zero ≡ zero → ⊥\nf ()\n" "not absurd"

let an_absurd_record_pattern_can_wait_for_an_index_refinement () =
  let record =
    {|
record ZeroOnly (n : ℕ) : Set where
  field
    evidence : n ≡ 0
|}
  in
  accepts
    (record
   ^ {|
absurd-first : ∀ {n} → .{{ZeroOnly n}} → n ≡ 1 → ⊥
absurd-first {{()}} refl

equality-first : ∀ {n} → n ≡ 1 → ZeroOnly n → ⊥
equality-first refl ()
|}
    );
  rejects
    (record ^ {|
inhabited : ∀ {n} → ZeroOnly n → n ≡ 0 → ⊥
inhabited () refl
|})
    "not absurd";
  rejects
    (record ^ "absurd : ZeroOnly 1 → ℕ\nabsurd () = unknown\n")
    "an absurd clause cannot have a right-hand side";
  rejects
    (record ^ {|
absurd : ZeroOnly 1 → ℕ
absurd ()
  where
    unchecked : ℕ
|})
    "unsupported: an absurd clause with auxiliary declarations"

let absurd_patterns_keep_record_and_field_guards () =
  rejects
    {|
record NoEta (n : ℕ) : Set where
  no-eta-equality
  field
    evidence : n ≡ 0

bad : ∀ {n} → NoEta n → n ≡ 1 → ⊥
bad () refl
|}
    "not absurd";
  rejects
    {|
record Coinductive (n : ℕ) : Set where
  coinductive
  field
    evidence : n ≡ 0

bad : ∀ {n} → Coinductive n → n ≡ 1 → ⊥
bad () refl
|}
    "unsupported: coinductive records";
  rejects
    {|
record Dependent (n : ℕ) : Set where
  field
    index : ℕ
    evidence : index ≡ n

bad : ∀ {n} → Dependent n → n ≡ 1 → ⊥
bad () refl
|}
    "not absurd"

let solution_instantiates_a_variable () =
  accepts
    {|
subst : ∀ (P : ℕ → Set) {m n} → m ≡ n → P m → P n
subst P refl p = p
sym : ∀ {m n : ℕ} → m ≡ n → n ≡ m
sym refl = refl
forced : (m n : ℕ) → m ≡ n → ℕ
forced m .m refl = m
|};
  rejects "forced : (m n : ℕ) → m ≡ n → ℕ\nforced m .(suc m) refl = m\n"
    "dot pattern"

let a_variable_bound_outside_the_clause_may_be_determined () =
  (* A definition is a function of the variables around it as well, so its
     indices may say what they are: a module's parameter, *)
  accepts
    {|
module M (n : ℕ) where
  f : n ≡ zero → ℕ
  f refl = 0
  g : n ≡ zero → n ≡ zero
  g refl = refl
t : M.f zero refl ≡ 0
t = refl
|};
  (* the variables of the clause a local definition stands in, *)
  accepts
    {|
trans′ : {x y z : ℕ} → x ≡ y → y ≡ z → x ≡ z
trans′ {x} {y} {z} x≡y y≡z = helper x≡y
  where
  helper : x ≡ y → x ≡ z
  helper refl = y≡z
|};
  (* and those around a function given by clauses. *)
  accepts
    {|
case_of_ : {A B : Set} → A → (A → B) → B
case x of f = f x
trans′ : {x y z : ℕ} → x ≡ y → y ≡ z → x ≡ z
trans′ x≡y y≡z = case x≡y of λ where refl → y≡z
sym′ : {x y : ℕ} → x ≡ y → y ≡ x
sym′ p = case p of λ { refl → refl }
|}

let reflexive_equations_need_k () =
  let uip = "uip : (x : ℕ) (p : x ≡ x) → p ≡ refl\nuip x refl = refl\n" in
  accepts uip;
  rejects ~options:"{-# OPTIONS --without-K #-}\n" uip "without K";
  rejects ~options:"{-# OPTIONS --cubical-compatible #-}\n" uip "without K";
  accepts ~options:"{-# OPTIONS --with-K #-}\n" uip;
  (* A variable on one side is solved, not deleted, so J is fine. *)
  accepts ~options:"{-# OPTIONS --without-K #-}\n"
    {|
J : {A : Set} {x : A} (P : (y : A) → x ≡ y → Set) → P x refl →
    {y : A} (p : x ≡ y) → P y p
J P base refl = base
|}

let equations_between_stuck_terms_are_undecided () =
  rejects {|
f : (g : ℕ → ℕ) (m n : ℕ) → g m ≡ g n → ℕ
f g m n refl = 0
|}
    "cannot decide whether the constructor refl applies"

let () =
  describe "indices"
    [
      it "should ensure that injectivity peels equal constructors"
        injectivity_peels_equal_constructors;
      it "should ensure that conflict and cycle rule a case out"
        conflict_and_cycle_rule_a_case_out;
      it "should use a later equality to decide an absurd record pattern"
        an_absurd_record_pattern_can_wait_for_an_index_refinement;
      it "should retain the guards on eta and dependent record fields"
        absurd_patterns_keep_record_and_field_guards;
      it "should ensure that solution instantiates a variable"
        solution_instantiates_a_variable;
      it
        "should ensure that a variable bound outside the clause may be \
         determined"
        a_variable_bound_outside_the_clause_may_be_determined;
      it "should ensure that reflexive equations need K"
        reflexive_equations_need_k;
      it "should ensure that equations between stuck terms are undecided"
        equations_between_stuck_terms_are_undecided;
    ]
