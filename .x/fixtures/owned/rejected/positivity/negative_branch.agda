-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

module negative_branch where

open import Agda.Builtin.Bool

data ⊥ : Set where

Shape : Bool → Set → Set
Shape true  A = A → ⊥
Shape false A = A

data Bad : Set where
  bad : Shape true Bad → Bad
