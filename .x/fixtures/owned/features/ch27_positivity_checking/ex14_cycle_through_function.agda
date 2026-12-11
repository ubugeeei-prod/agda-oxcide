-- feature: positivity_checking/mutual_blocks
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- A function defined in the same mutual block as the data type is not
-- unfolded: the occurrence passes through its clauses.
module ch27_positivity_checking.ex14_cycle_through_function where

data ⊥ : Set where

data Bad : Set
Arg : Set

Arg = Bad → ⊥

data Bad where
  bad : Arg → Bad
