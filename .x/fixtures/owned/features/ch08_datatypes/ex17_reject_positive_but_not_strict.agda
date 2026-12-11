-- feature: datatypes/strict positivity
-- expect: reject
-- agda-error: Twice is not strictly positive, because it occurs
module ch08_datatypes.ex17_reject_positive_but_not_strict where

-- An occurrence to the left of two arrows is positive but not strictly
-- positive, and is rejected as well.

open import Agda.Builtin.Nat

data Twice : Set where
  twice : ((Twice → Nat) → Nat) → Twice
