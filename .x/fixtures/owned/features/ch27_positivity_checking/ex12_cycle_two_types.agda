-- feature: positivity_checking/mutual_blocks
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- Positivity is checked across a mutual block: `Even` occurs negatively in
-- `Odd`, which occurs in `Even`.
module ch27_positivity_checking.ex12_cycle_two_types where

data ⊥ : Set where

data Even : Set
data Odd  : Set

data Even where
  zero : Even
  next : Odd → Even

data Odd where
  next : (Even → ⊥) → Odd
