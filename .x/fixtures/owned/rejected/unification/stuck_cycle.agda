-- Pinned Agda 2.8.0 rejects this module with [UnsolvedConstraints].

{-# OPTIONS --safe --without-K #-}

module stuck_cycle where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data ⊥ : Set where

pred : Nat → Nat
pred zero    = zero
pred (suc m) = m

-- n occurs in suc (pred n) only under the stuck call pred n, so the
-- equation is not a cycle. It holds for n = 1, and an absurd pattern
-- here would prove ⊥.
never : (n : Nat) → n ≡ suc (pred n) → ⊥
never n ()

absurd : ⊥
absurd = never 1 refl
