-- Pinned Agda 2.8.0 rejects this module with [UnsolvedConstraints].
{-# OPTIONS --inversion-max-depth=10 #-}

-- It also warns [InversionDepthReached] and reports [UnsolvedMetaVariables].

module inversion_depth_limit where

-- twice ?m = suc (twice ?n) has no solution, and each inversion of twice
-- leaves another equation of the same shape. Past the inversion depth the
-- equation waits, so the metavariables are reported unsolved rather than
-- the checking budget exhausted.

open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Equality using (_≡_; refl)

data Empty : Set where

twice : Nat → Nat
twice zero = zero
twice (suc n) = suc (suc (twice n))

postulate
  odd : (m n : Nat) → twice m ≡ suc (twice n) → Empty

loop : Empty
loop = odd _ _ refl
