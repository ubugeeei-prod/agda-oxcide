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
