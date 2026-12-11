-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].
{-# OPTIONS --guardedness #-}

module eta_conflicting_pragma where
open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)

-- The pragma conflicts with the declaration, so R keeps no eta.
record R : Set where
  coinductive; no-eta-equality
  field f : ℕ

{-# ETA R #-}

expanded : (x : R) → x ≡ record { f = R.f x }
expanded x = refl
