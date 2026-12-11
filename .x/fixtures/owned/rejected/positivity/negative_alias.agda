-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

module negative_alias where

open import Agda.Builtin.Nat

Reader : Set → Set
Reader A = A → Nat

data Bad : Set where
  bad : Reader Bad → Bad
