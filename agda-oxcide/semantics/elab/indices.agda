{-# OPTIONS --safe --without-K #-}

module indices where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)

data ⊥ : Set where

infix 3 ¬_

¬_ : Set → Set
¬ A = A → ⊥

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

-- Deletion: a reflexive equation x = x carries no information, but removing
-- it by matching is uniqueness of identity proofs. With --without-K the
-- unifier refuses; the statement below is exactly what it would assume.
Deletion : Set₁
Deletion = ∀ (A : Set) (x : A) (p : x ≡ x) → p ≡ refl

-- This file is checked with --without-K, so no proof of Deletion is given.
-- The executable cases check that such a match is rejected under the flag.
