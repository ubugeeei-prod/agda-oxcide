-- feature: recordtypes/eta-expansion
-- expect: reject
-- agda-error: x != record { a = R.a x ; b = R.b x } of type R
module ch09_recordtypes.ex26_reject_no_eta_equality where

-- `no-eta-equality` disables the η rule, so the same equation no longer
-- holds by `refl`.

open import Agda.Builtin.Equality

postulate
  A B : Set

record R : Set where
  no-eta-equality
  field
    a : A
    b : B

eta-R : (x : R) → x ≡ record { a = R.a x ; b = R.b x }
eta-R x = refl
