{-# OPTIONS --safe --without-K #-}

module dashboard where

open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Equality using (_≡_; refl)

data _≤_ : Nat → Nat → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

-- A progress bar cannot present more completed work than its stated scope.
filled : Nat → Nat → Nat
filled zero done = zero
filled (suc total) zero = zero
filled (suc total) (suc done) = suc (filled total done)

bounded : ∀ total done → filled total done ≤ total
bounded zero done = z≤n
bounded (suc total) zero = z≤n
bounded (suc total) (suc done) = s≤s (bounded total done)

-- The native renderer validates scopes and finite measurements before
-- scaling. Native tests cover CSV parsing and SVG escaping. This model does
-- not establish line coverage, native refinement, or floating-point accuracy.
