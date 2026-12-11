-- feature: positivity_checking/strict_positivity
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- note: A doubly negated occurrence is positive but not strictly positive;
-- note: Agda requires strict positivity.
module ch27_positivity_checking.ex03_positive_not_strict where

data ⊥ : Set where

data Cont : Set where
  cont : ((Cont → ⊥) → ⊥) → Cont
