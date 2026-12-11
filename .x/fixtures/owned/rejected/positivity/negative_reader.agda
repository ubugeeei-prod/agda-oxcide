-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

module negative_reader where

open import Agda.Builtin.Nat

record Reader (A : Set) : Set where
  field
    run : A → Nat

data Bad : Set where
  bad : Reader Bad → Bad
