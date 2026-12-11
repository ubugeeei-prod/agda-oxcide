-- Pinned Agda 2.8.0 rejects this module with [NotStrictlyPositive].

module negative_axiom where

postulate
  F : Set → Set

data Bad : Set where
  bad : F Bad → Bad
