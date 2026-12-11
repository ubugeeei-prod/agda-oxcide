-- feature: recordtypes/building records from modules
-- expect: accept
module ch09_recordtypes.ex14_building_from_modules where

-- A record expression can take fields from a module's definitions; an
-- explicit field takes precedence over one from a module.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

record R : Set where
  field
    x y z : Nat

module M where
  x = 1
  y = 2
  z = 9

r : R
r = record { M ; z = 3 }

z-is-explicit : R.z r ≡ 3
z-is-explicit = refl
