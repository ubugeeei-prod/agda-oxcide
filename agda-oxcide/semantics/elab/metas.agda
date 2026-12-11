{-# OPTIONS --safe --without-K #-}

module metas where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma using (Σ; _,_)

module NominalEnum where
  data Kind : Set where first second : Kind
  data Flag : Set where on off : Flag

  data Selected : Set where selected : Selected
  data Unselected : Set where unselected : Unselected

  Pick : Flag → Set
  Pick on = Selected
  Pick off = Unselected

  data Front (A : Set) : Set where front : Front A
  data Back (A : Set) : Set where back : Back A

  Shape : Kind → Set → Set
  Shape first A = Front A
  Shape second A = Back A

  make : {k : Kind} {f : Flag} → Shape k (Pick f)
  make {first} = front
  make {second} = back

  inferred-front : Front Selected
  inferred-front = make

  inferred-back : Back Unselected
  inferred-back = make

  known-front : inferred-front ≡ make {first} {on}
  known-front = refl

  known-back : inferred-back ≡ make {second} {off}
  known-back = refl

module ZeroIndex where
  data Fin : ℕ → Set where
    fzero : ∀ {n} → Fin (suc n)
    fsuc : ∀ {n} → Fin n → Fin (suc n)

  rank : ∀ {n} → Fin n → ℕ
  rank fzero = zero
  rank (fsuc i) = suc (rank i)

  infer-index : ∀ n → (∀ {i j : Fin (suc n)} → rank i ≡ rank j → ℕ) → ℕ
  infer-index n prove = prove {fzero} refl

  inferred-zero : infer-index 4 (λ {i} {j} _ → rank j) ≡ 0
  inferred-zero = refl

module ConstantFamily where
  Pair : Set
  Pair = Σ ℕ (λ _ → ℕ)

  uncurry : {C : Pair → Set} → ((x y : ℕ) → C (x , y)) → (p : Pair) → C p
  uncurry f (x , y) = f x y

  -- The result family can be Nat for every pair.
  pair-sum : (x y : ℕ) → uncurry _+_ (x , y) ≡ x + y
  pair-sum x y = refl

module IrrelevantEvidence where
  data Evidence : ℕ → Set where
    step : (n : ℕ) → Evidence (suc n)

  probe : (n : ℕ) → .(Evidence n) → ℕ
  probe zero _ = zero
  probe (suc n) _ = n

  inherit : (n : ℕ) (witness : Evidence n) → probe n _ ≡ probe n witness
  inherit n witness = refl

  insensitive : (n : ℕ) (left right : Evidence n) → probe n left ≡ probe n right
  insensitive n left right = refl

  reduction : probe 4 (step 3) ≡ 3
  reduction = refl

module RecursiveResult where
  data Index : ℕ → Set where
    first : ∀ {n} → Index (suc n)
    next : ∀ {n} → Index n → Index (suc n)

  rank : ∀ {n} → Index n → ℕ
  rank first = zero
  rank (next i) = suc (rank i)

  embed : ∀ {n} {i : Index (suc n)} → Index (rank i) → Index n
  embed {n = suc n} {i = next i} first = first
  embed {n = suc n} {i = next i} (next j) = next (embed j)

  embed-next : ∀ {n} (i : Index n) → Index (suc (rank i)) → Index n
  embed-next i j = embed j

  reduction : embed-next (next (first {n = zero})) first ≡ first
  reduction = refl

-- A function type (x : A) → B lives in the least universe above those of A
-- and B. When an implicit argument is solved, the universe of its solution
-- must fit the universe its position demands; these are the order facts used.

infix 4 _≤_

data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

infixl 6 _⊔_

_⊔_ : ℕ → ℕ → ℕ
zero ⊔ n = n
suc m ⊔ zero = suc m
suc m ⊔ suc n = suc (m ⊔ n)

≤-refl : ∀ n → n ≤ n
≤-refl zero = z≤n
≤-refl (suc n) = s≤s (≤-refl n)

≤-trans : ∀ {l m n} → l ≤ m → m ≤ n → l ≤ n
≤-trans z≤n q = z≤n
≤-trans (s≤s p) (s≤s q) = s≤s (≤-trans p q)

-- The sort of a function type is above the sort of its domain …
domain≤ : ∀ m n → m ≤ m ⊔ n
domain≤ zero n = z≤n
domain≤ (suc m) zero = ≤-refl (suc m)
domain≤ (suc m) (suc n) = s≤s (domain≤ m n)

-- … and above the sort of its codomain …
codomain≤ : ∀ m n → n ≤ m ⊔ n
codomain≤ zero n = ≤-refl n
codomain≤ (suc m) zero = z≤n
codomain≤ (suc m) (suc n) = s≤s (codomain≤ m n)

-- … and it is the least such sort.
⊔-least : ∀ {m n k} → m ≤ k → n ≤ k → m ⊔ n ≤ k
⊔-least z≤n q = q
⊔-least (s≤s p) z≤n = s≤s p
⊔-least (s≤s p) (s≤s q) = s≤s (⊔-least p q)

-- A level that is its own least upper bound with another is above it: the
-- test used when a constructor must fit in its datatype's universe.
⊔-absorb⇒≤ : ∀ m n → m ⊔ n ≡ n → m ≤ n
⊔-absorb⇒≤ zero n p = z≤n
⊔-absorb⇒≤ (suc m) (suc n) p = s≤s (⊔-absorb⇒≤ m n (suc-injective p))
  where
  suc-injective : ∀ {a b} → suc a ≡ suc b → a ≡ b
  suc-injective refl = refl

≤⇒⊔-absorb : ∀ {m n} → m ≤ n → m ⊔ n ≡ n
≤⇒⊔-absorb z≤n = refl
≤⇒⊔-absorb (s≤s p) rewrite ≤⇒⊔-absorb p = refl

-- A metavariable whose type is a record with eta-equality is replaced by the
-- record's constructor applied to metavariables for the fields. Nothing is
-- guessed by that: every value of the record has this form.

record Unit : Set where
  constructor unit

record _×_ (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B

open _×_

-- A record without fields has one value, so the metavariable is solved,
unit-unique : (x : Unit) → x ≡ unit
unit-unique x = refl

-- through records of such records as well,
units-unique : (x : Unit × (Unit × Unit)) → x ≡ (unit , (unit , unit))
units-unique x = refl

-- and for any other record the expansion loses no solution.
expand : ∀ {A B : Set} (x : A × B) → x ≡ (fst x , snd x)
expand x = refl

-- A function into a singleton is known pointwise, so the checker can
-- synthesize the lambda for an omitted term.
unit-function : ℕ → Unit × Unit
unit-function = _

unit-function-β : (n : ℕ) → unit-function n ≡ (unit , unit)
unit-function-β n = refl

-- Levels with variables, and the obligations themselves, are covered by the
-- executable cases.
