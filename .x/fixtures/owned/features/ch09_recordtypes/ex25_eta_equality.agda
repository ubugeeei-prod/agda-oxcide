-- feature: recordtypes/eta-expansion
-- expect: accept
module ch09_recordtypes.ex25_eta_equality where

-- Non-recursive records have η-equality: every value equals the record
-- built from its projections.

open import Agda.Builtin.Equality

postulate
  A B C : Set

record R : Set where
  field
    a : A
    b : B
    c : C

eta-R : (x : R) → x ≡ record { a = R.a x ; b = R.b x ; c = R.c x }
eta-R x = refl
