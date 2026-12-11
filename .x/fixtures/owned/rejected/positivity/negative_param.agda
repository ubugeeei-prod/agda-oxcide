-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

module negative_param where

data ⊥ : Set where

data Fun (A : Set) : Set where
  fun : (A → ⊥) → Fun A

data Bad : Set where
  bad : Fun Bad → Bad
