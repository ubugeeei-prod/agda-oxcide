-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module successor_family where

-- The family F is applied to suc x, which a solution can match on. Both
-- the constant family and λ { zero → ⊥ ; (suc _) → Nat } fit, so pinned
-- Agda 2.8.0 leaves F unsolved.

open import Agda.Builtin.Nat using (Nat; suc)

family : (F : Nat → Set) → ((x : Nat) → F (suc x)) → Set
family F g = Nat

pred : Nat → Nat
pred n = n

open-family : Set
open-family = family _ pred
