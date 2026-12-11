-- feature: recordtypes/building records from modules
-- expect: accept
module ch09_recordtypes.ex15_building_from_applied_modules where

-- The modules may be applied to arguments and carry import directives.

open import Agda.Builtin.Nat

record R : Set where
  field
    x y z : Nat

module M where
  x = 1
  y = 2

module M2 (a : Nat) where
  w = a
  z = a + a

r2 : Nat → R
r2 a = record { M hiding (y) ; M2 a renaming (w to y) }
