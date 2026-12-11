-- feature: positivity_checking/mutual_blocks
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- note: A negative cycle through a record and a data type in one mutual
-- note: block yields ⊥ just like a direct one.
module ch27_positivity_checking.ex13_cycle_through_fields where

data ⊥ : Set where

data Bad : Set
record Neg : Set

record Neg where
  inductive
  constructor neg
  field run : Bad → ⊥

data Bad where
  bad : Neg → Bad

unbad : Bad → ⊥
unbad (bad (neg f)) = f (bad (neg f))

absurd : ⊥
absurd = unbad (bad (neg unbad))
