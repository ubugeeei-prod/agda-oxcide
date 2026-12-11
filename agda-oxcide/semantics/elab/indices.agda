{-# OPTIONS --safe --without-K #-}

module indices where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma using (Σ; _,_)

data ⊥ : Set where

infix 3 ¬_

¬_ : Set → Set
¬ A = A → ⊥

-- Eta expansion introduces no new information about the two families.
eta-index : (F G : ℕ → ℕ → Set) →
            (λ x y → F x y) ≡ (λ x y → G x y) → F 0 1 ≡ G 0 1
eta-index F G refl = refl

eta-index-β : eta-index (λ _ _ → ℕ) (λ _ _ → ℕ) refl ≡ refl
eta-index-β = refl

transport-field : ∀ {A : Set} (B : A → Set) {x y} → x ≡ y → B x → B y
transport-field B refl value = value

module PairEquality {A : Set} {B : A → Set} {p@(x , u) q@(y , v) : Σ A B} where
  from-fields : Σ (x ≡ y) (λ eq → transport-field B eq u ≡ v) → p ≡ q
  from-fields (refl , refl) = refl

-- Matching on a value of an indexed family unifies the family's indices with
-- those of each constructor. The unifier uses four rules; these are the facts
-- about constructors that justify them, stated for ℕ.

-- Injectivity: c x = c y reduces to x = y.
injectivity : ∀ {m n} → suc m ≡ suc n → m ≡ n
injectivity refl = refl

-- Conflict: distinct constructors are never equal, so the case is impossible.
conflict : ∀ {n} → ¬ (zero ≡ suc n)
conflict ()

conflict′ : ∀ {n} → ¬ (suc n ≡ zero)
conflict′ ()

-- Cycle: a value is never a proper part of itself, so the case is impossible.
cycle : ∀ n → ¬ (n ≡ suc n)
cycle zero ()
cycle (suc n) p = cycle n (injectivity p)

cycle₂ : ∀ n → ¬ (n ≡ suc (suc n))
cycle₂ zero ()
cycle₂ (suc n) p = cycle₂ n (injectivity p)

-- Solution: an equation x = t with x a variable is eliminated by replacing x.
-- Anything that holds of t holds of x.
solution : ∀ (P : ℕ → Set) {x t} → x ≡ t → P t → P x
solution P refl p = p

solution′ : ∀ (P : ℕ → Set) {x t} → t ≡ x → P t → P x
solution′ P refl p = p

-- Injectivity repeats through nested constructors.
injectivity₂ : ∀ {m n} → suc (suc m) ≡ suc (suc n) → m ≡ n
injectivity₂ p = injectivity (injectivity p)

-- The indices of these values already fix both arguments preceding the
-- evidence. Matching their equality determines the evidence, without any
-- reflexive equation on the fixed arguments.
infix 4 _≤_

data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

evidence-injectivity : ∀ {m n} {p q : m ≤ n} → s≤s p ≡ s≤s q → p ≡ q
evidence-injectivity refl = refl

-- A constructor can carry the path that determines an earlier index.
-- The occurrence of refl in the nested witness determines y by path induction.
module DependentWitness where
  data At {A : Set} (x : A) : A → Set where
    at : ∀ {y} → x ≡ y → At x y

  data Mark {A : Set} {x : A} : (y : A) → At x y → A → Set where
    marked : Mark x (at refl) x

  unique : ∀ {A : Set} {x y u v : A} {witness : At x y} →
           Mark y witness u → Mark y witness v → u ≡ v
  unique marked marked = refl

-- Deletion: a reflexive equation x = x carries no information, but removing
-- it by matching is uniqueness of identity proofs. With --without-K the
-- unifier refuses; the statement below is exactly what it would assume.
Deletion : Set₁
Deletion = ∀ (A : Set) (x : A) (p : x ≡ x) → p ≡ refl

-- This file is checked with --without-K, so no proof of Deletion is given.
-- The executable cases check that such a match is rejected under the flag.

-- A record with eta-equality has a value exactly when each field has one, so
-- one empty field makes the record empty and an absurd pattern may stand for
-- it. A datatype is different: its constructors are looked at, not what they
-- take.
record _×_ (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B

open _×_

empty-field₁ : ∀ {A B : Set} → ¬ A → ¬ (A × B)
empty-field₁ ¬a p = ¬a (fst p)

empty-field₂ : ∀ {A B : Set} → ¬ B → ¬ (A × B)
empty-field₂ ¬b p = ¬b (snd p)

-- The rule reaches through records nested in records.
empty-nested : ∀ {A B C : Set} → ¬ C → ¬ (A × (B × C))
empty-nested ¬c = empty-field₂ (empty-field₂ ¬c)

-- The converse: a record whose fields all have values has one.
inhabited : ∀ {A B : Set} → A → B → A × B
inhabited a b = a , b

-- Refining n through the equality makes the record's field empty.
record ZeroOnly (n : ℕ) : Set where
  field
    evidence : n ≡ zero

absurd-before-equality : ∀ {n} → .{{ZeroOnly n}} → n ≡ suc zero → ⊥
absurd-before-equality {{()}} refl

absurd-after-equality : ∀ {n} → n ≡ suc zero → ZeroOnly n → ⊥
absurd-after-equality refl ()

------------------------------------------------------------------------
-- The cycle rule needs a strongly rigid occurrence

-- `unify_indices` meets an equation `x = t` with x a flexible variable.
-- If x occurs in t, the equation is impossible only when the occurrence is
-- strongly rigid: reached from the root of t through constructors alone.
-- An occurrence under a function call, such as n in `suc (pred n)`, does
-- not rule the equation out: n = 1 solves it. Treating every occurrence
-- under a constructor head as a cycle would let a clause refute a
-- satisfiable equation and prove ⊥.
--
-- The model is first-order. A term is a variable, a constructor applied to
-- terms, or a stuck head (a defined function, postulate, or projection)
-- applied to terms. A value is a finite tree of constructors, so the model
-- covers inductive datatypes only; coinductive constructors (a stream
-- `xs = cons a xs` is solvable) and records with eta-equality are not
-- modelled, and the rule below must not be read as covering them. Stuck heads may denote any function on values. It omits
-- binders, metavariables, literals, and the other unification rules. This
-- is a specification of the rule. It is not a proof about `indices.ml`;
-- the executable cases in `indices_test.ml` check the implementation.

module Occurs where
  open import Agda.Builtin.Nat using (_+_; _==_)
  open import Agda.Builtin.Bool using (Bool; true; false)
  open import Agda.Builtin.List using (List; []; _∷_)

  data Term : Set where
    var : ℕ → Term
    con : ℕ → List Term → Term
    stuck : ℕ → List Term → Term

  data Value : Set where
    node : ℕ → List Value → Value

  -- An assignment of values to variables, and a meaning for each stuck head.
  Assignment : Set
  Assignment = ℕ → Value

  Heads : Set
  Heads = ℕ → List Value → Value

  mutual
    eval : Assignment → Heads → Term → Value
    eval σ φ (var x) = σ x
    eval σ φ (con c ts) = node c (evals σ φ ts)
    eval σ φ (stuck f ts) = φ f (evals σ φ ts)

    evals : Assignment → Heads → List Term → List Value
    evals σ φ [] = []
    evals σ φ (t ∷ ts) = eval σ φ t ∷ evals σ φ ts

  -- x occurs in t from the root through constructors alone.
  mutual
    data Rigid (x : ℕ) : Term → Set where
      here : Rigid x (var x)
      under : ∀ {c ts} → RigidIn x ts → Rigid x (con c ts)

    data RigidIn (x : ℕ) : List Term → Set where
      now : ∀ {t ts} → Rigid x t → RigidIn x (t ∷ ts)
      later : ∀ {t ts} → RigidIn x ts → RigidIn x (t ∷ ts)

  -- x occurs anywhere in t, the test that `mentions` performs.
  mutual
    data Mentions (x : ℕ) : Term → Set where
      here : Mentions x (var x)
      in-con : ∀ {c ts} → MentionsIn x ts → Mentions x (con c ts)
      in-stuck : ∀ {f ts} → MentionsIn x ts → Mentions x (stuck f ts)

    data MentionsIn (x : ℕ) : List Term → Set where
      now : ∀ {t ts} → Mentions x t → MentionsIn x (t ∷ ts)
      later : ∀ {t ts} → MentionsIn x ts → MentionsIn x (t ∷ ts)

  ≤-refl : ∀ n → n ≤ n
  ≤-refl zero = z≤n
  ≤-refl (suc n) = s≤s (≤-refl n)

  ≤-trans : ∀ {l m n} → l ≤ m → m ≤ n → l ≤ n
  ≤-trans z≤n q = z≤n
  ≤-trans (s≤s p) (s≤s q) = s≤s (≤-trans p q)

  ≤-left : ∀ m n → m ≤ m + n
  ≤-left zero n = z≤n
  ≤-left (suc m) n = s≤s (≤-left m n)

  ≤-right : ∀ m n → n ≤ m + n
  ≤-right zero n = ≤-refl n
  ≤-right (suc m) n = ≤-trans (≤-right m n) (≤-suc (m + n))
    where
    ≤-suc : ∀ k → k ≤ suc k
    ≤-suc zero = z≤n
    ≤-suc (suc k) = s≤s (≤-suc k)

  suc-≰ : ∀ n → suc n ≤ n → ⊥
  suc-≰ (suc n) (s≤s p) = suc-≰ n p

  -- The number of constructors in a value.
  mutual
    size : Value → ℕ
    size (node c vs) = suc (sizes vs)

    sizes : List Value → ℕ
    sizes [] = 0
    sizes (v ∷ vs) = size v + sizes vs

  -- A strongly rigid occurrence's value is part of the whole value.
  mutual
    rigid-part : ∀ {x t} σ φ → Rigid x t → size (σ x) ≤ size (eval σ φ t)
    rigid-part {x} σ φ here = ≤-refl (size (σ x))
    rigid-part σ φ (under inside) = ≤-trans (rigid-parts σ φ inside) (≤-right 1 _)

    rigid-parts : ∀ {x ts} σ φ → RigidIn x ts → size (σ x) ≤ sizes (evals σ φ ts)
    rigid-parts {ts = t ∷ ts} σ φ (now inside) =
      ≤-trans (rigid-part σ φ inside) (≤-left (size (eval σ φ t)) _)
    rigid-parts {ts = t ∷ ts} σ φ (later inside) =
      ≤-trans (rigid-parts σ φ inside) (≤-right (size (eval σ φ t)) _)

  cong-size : ∀ {u v} → u ≡ v → size u ≡ size v
  cong-size refl = refl

  ≡-≤ : ∀ {m n} → m ≡ n → m ≤ n
  ≡-≤ {m} refl = ≤-refl m

  -- Cycle: a strongly rigid occurrence below a constructor makes `x = t`
  -- false under every assignment and every meaning of the stuck heads.
  rigid-cycle : ∀ {x c ts} → RigidIn x ts →
    ∀ σ φ → ¬ (σ x ≡ eval σ φ (con c ts))
  rigid-cycle inside σ φ equal =
    suc-≰ _ (≤-trans (s≤s (rigid-parts σ φ inside)) (≡-≤ (cong-size (sym′ equal))))
    where
    sym′ : ∀ {A : Set} {a b : A} → a ≡ b → b ≡ a
    sym′ refl = refl

  -- An occurrence under a stuck head does not: `n = suc (pred n)` mentions
  -- n below the constructor suc, yet n = 1 solves it.
  pred-term : Term
  pred-term = con 1 (stuck 0 (var 0 ∷ []) ∷ [])

  one : Value
  one = node 1 (node 0 [] ∷ [])

  predecessor : Heads
  predecessor f (node 1 (v ∷ []) ∷ []) = v
  predecessor f vs = node 0 []

  mentioned : Mentions 0 pred-term
  mentioned = in-con (now (in-stuck (now here)))

  solved : (λ _ → one) 0 ≡ eval (λ _ → one) predecessor pred-term
  solved = refl

  -- So refuting every equation whose constructor-headed side mentions the
  -- variable is unsound: some such equation has a solution.
  mentions-unsound : ¬ (∀ {x c ts} → MentionsIn x ts → ∀ σ φ → ¬ (σ x ≡ eval σ φ (con c ts)))
  mentions-unsound refute =
    refute {0} {1} {stuck 0 (var 0 ∷ []) ∷ []} (now (in-stuck (now here))) (λ _ → one) predecessor refl

  -- The same equation on ℕ, as the elaborator sees it.
  pred : ℕ → ℕ
  pred zero = zero
  pred (suc n) = n

  pred-solvable : Σ ℕ (λ n → n ≡ suc (pred n))
  pred-solvable = suc zero , refl

  -- A decision procedure for strong rigidity. Its `true` answers are sound,
  -- so a unifier that reports a cycle only when it returns `true` is sound.
  _∨_ : Bool → Bool → Bool
  true ∨ b = true
  false ∨ b = b

  mutual
    rigid? : ℕ → Term → Bool
    rigid? x (var y) = x == y
    rigid? x (con c ts) = rigid-in? x ts
    rigid? x (stuck f ts) = false

    rigid-in? : ℕ → List Term → Bool
    rigid-in? x [] = false
    rigid-in? x (t ∷ ts) = rigid? x t ∨ rigid-in? x ts

  ==-sound : ∀ m n → (m == n) ≡ true → m ≡ n
  ==-sound zero zero p = refl
  ==-sound (suc m) (suc n) p = cong-suc (==-sound m n p)
    where
    cong-suc : ∀ {a b} → a ≡ b → suc a ≡ suc b
    cong-suc refl = refl

  mutual
    rigid?-sound : ∀ x t → rigid? x t ≡ true → Rigid x t
    rigid?-sound x (var y) found with ==-sound x y found
    ... | refl = here
    rigid?-sound x (con c ts) found = under (rigid-in?-sound x ts found)

    rigid-in?-sound : ∀ x ts → rigid-in? x ts ≡ true → RigidIn x ts
    rigid-in?-sound x (t ∷ ts) found with rigid? x t in at
    ... | true = now (rigid?-sound x t at)
    ... | false = later (rigid-in?-sound x ts found)

  -- The checked rule: a cycle is reported only for a strongly rigid
  -- occurrence below a constructor, and then no assignment solves it.
  decided-cycle : ∀ x c ts → rigid-in? x ts ≡ true →
    ∀ σ φ → ¬ (σ x ≡ eval σ φ (con c ts))
  decided-cycle x c ts found = rigid-cycle (rigid-in?-sound x ts found)

  -- Solution: when x does not occur in t at all, assigning x the value of t
  -- solves `x = t`, so such an equation is never impossible.
  mutual
    mentions? : ℕ → Term → Bool
    mentions? x (var y) = x == y
    mentions? x (con c ts) = mentions-in? x ts
    mentions? x (stuck f ts) = mentions-in? x ts

    mentions-in? : ℕ → List Term → Bool
    mentions-in? x [] = false
    mentions-in? x (t ∷ ts) = mentions? x t ∨ mentions-in? x ts

  update : Assignment → ℕ → Value → Assignment
  update σ x v y with x == y
  ... | true = v
  ... | false = σ y

  ==-refl : ∀ n → (n == n) ≡ true
  ==-refl zero = refl
  ==-refl (suc n) = ==-refl n

  update-at : ∀ σ x v → update σ x v x ≡ v
  update-at σ x v with x == x | ==-refl x
  ... | true | refl = refl

  ∨-false : ∀ a b → (a ∨ b) ≡ false → Σ (a ≡ false) (λ _ → b ≡ false)
  ∨-false false false refl = refl , refl

  mutual
    fresh-eval : ∀ σ φ x v t → mentions? x t ≡ false → eval (update σ x v) φ t ≡ eval σ φ t
    fresh-eval σ φ x v (var y) fresh with x == y
    fresh-eval σ φ x v (var y) () | true
    ... | false = refl
    fresh-eval σ φ x v (con c ts) fresh = cong-node (fresh-evals σ φ x v ts fresh)
      where
      cong-node : ∀ {us vs} → us ≡ vs → node c us ≡ node c vs
      cong-node refl = refl
    fresh-eval σ φ x v (stuck f ts) fresh = cong-head (fresh-evals σ φ x v ts fresh)
      where
      cong-head : ∀ {us vs} → us ≡ vs → φ f us ≡ φ f vs
      cong-head refl = refl

    fresh-evals : ∀ σ φ x v ts → mentions-in? x ts ≡ false →
      evals (update σ x v) φ ts ≡ evals σ φ ts
    fresh-evals σ φ x v [] fresh = refl
    fresh-evals σ φ x v (t ∷ ts) fresh with ∨-false (mentions? x t) _ fresh
    ... | head , rest with fresh-eval σ φ x v t head | fresh-evals σ φ x v ts rest
    ... | p | q = cong-∷ p q
      where
      cong-∷ : ∀ {a b : Value} {as bs} → a ≡ b → as ≡ bs → (a ∷ as) ≡ (b ∷ bs)
      cong-∷ refl refl = refl

  solution-solves : ∀ σ φ x t → mentions? x t ≡ false →
    let σ′ = update σ x (eval σ φ t) in σ′ x ≡ eval σ′ φ t
  solution-solves σ φ x t fresh =
    trans′ (update-at σ x (eval σ φ t)) (sym′ (fresh-eval σ φ x (eval σ φ t) t fresh))
    where
    sym′ : ∀ {A : Set} {a b : A} → a ≡ b → b ≡ a
    sym′ refl = refl
    trans′ : ∀ {A : Set} {a b c : A} → a ≡ b → b ≡ c → a ≡ c
    trans′ refl q = q

------------------------------------------------------------------------
-- Natural-number literals are constructor trees

-- `unify_indices` decides an equation between a `Nat` literal and a
-- literal or a constructor without unfolding the literal: equal literals
-- agree, `n = zero` holds only for n = 0, `n = suc t` becomes `n - 1 = t`
-- for n > 0, and every other case is impossible. In the term model of
-- `Occurs` a literal stands for its constructor tree, with constructor 0
-- as `zero` and 1 as `suc`. The proofs below show that each of these
-- decisions keeps exactly the solutions of the equation it replaces. They
-- do not cover other literal types, which are compared by value, or
-- whether the elaborator's `ZERO` and `SUC` builtins are these
-- constructors.

module Literals where
  open import Agda.Builtin.List using (List; []; _∷_)
  open Occurs using (Term; con; Value; node; eval; Assignment; Heads)

  lit : ℕ → Term
  lit zero = con 0 []
  lit (suc n) = con 1 (lit n ∷ [])

  numeral : ℕ → Value
  numeral zero = node 0 []
  numeral (suc n) = node 1 (numeral n ∷ [])

  -- A literal has the same value under every assignment.
  lit-value : ∀ σ φ n → eval σ φ (lit n) ≡ numeral n
  lit-value σ φ zero = refl
  lit-value σ φ (suc n) rewrite lit-value σ φ n = refl

  peel : ∀ {u v} → node 1 (u ∷ []) ≡ node 1 (v ∷ []) → u ≡ v
  peel refl = refl

  -- Equal literals agree and different ones conflict.
  numeral-injective : ∀ m n → numeral m ≡ numeral n → m ≡ n
  numeral-injective zero zero equal = refl
  numeral-injective zero (suc n) ()
  numeral-injective (suc m) zero ()
  numeral-injective (suc m) (suc n) equal with numeral-injective m n (peel equal)
  ... | refl = refl

  -- A literal against a constructor: either `zero` with no fields and the
  -- literal 0, or `suc` with one field holding the predecessor. Any other
  -- constructor or field count, and 0 against `suc`, are impossible.
  data Against (n c : ℕ) (vs : List Value) : Set where
    at-zero : n ≡ 0 → c ≡ 0 → vs ≡ [] → Against n c vs
    at-suc : ∀ k → n ≡ suc k → c ≡ 1 → vs ≡ (numeral k ∷ []) → Against n c vs

  against : ∀ n c vs → numeral n ≡ node c vs → Against n c vs
  against zero .0 .[] refl = at-zero refl refl refl
  against (suc k) .1 .(numeral k ∷ []) refl = at-suc k refl refl refl

  -- So `suc k = suc t` holds exactly when `k = t` does …
  suc-step : ∀ σ φ k t →
    numeral (suc k) ≡ eval σ φ (con 1 (t ∷ [])) → numeral k ≡ eval σ φ t
  suc-step σ φ k t equal = peel equal

  suc-step′ : ∀ σ φ k t →
    numeral k ≡ eval σ φ t → numeral (suc k) ≡ eval σ φ (con 1 (t ∷ []))
  suc-step′ σ φ k t equal rewrite equal = refl

  -- … `0 = suc t` never holds …
  zero-suc : ∀ σ φ t → ¬ (numeral 0 ≡ eval σ φ (con 1 (t ∷ [])))
  zero-suc σ φ t ()

  -- … and no literal equals a constructor other than `zero` and `suc`.
  other : ∀ σ φ n c ts → ¬ (c ≡ 0) → ¬ (c ≡ 1) → ¬ (numeral n ≡ eval σ φ (con c ts))
  other σ φ n c ts not-zero not-suc equal with against n c _ equal
  ... | at-zero _ is-zero _ = not-zero is-zero
  ... | at-suc _ _ is-suc _ = not-suc is-suc
