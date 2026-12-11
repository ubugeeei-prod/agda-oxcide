-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

module negative where

open import Agda.Builtin.Nat

data Bad : Set where
  bad : (Bad → Nat) → Bad
