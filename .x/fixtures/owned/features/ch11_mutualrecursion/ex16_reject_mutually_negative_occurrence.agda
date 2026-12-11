-- feature: mutualrecursion/old-style mutual blocks
-- expect: reject
-- agda-error: is not strictly positive, because it occurs
module ch11_mutualrecursion.ex16_reject_mutually_negative_occurrence where

-- Positivity is checked across a mutual block: `Odd` occurs negatively in
-- `Even`, which `Odd` in turn refers to.

open import Agda.Builtin.Nat

mutual
  data Even : Set where
    even : (Odd → Nat) → Even

  data Odd : Set where
    odd : Even → Odd
