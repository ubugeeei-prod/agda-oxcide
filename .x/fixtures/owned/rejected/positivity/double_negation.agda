-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

module double_negation where

open import Agda.Builtin.Nat

data Bad : Set where
  bad : ((Bad → Nat) → Nat) → Bad
