-- feature: module_system/datatype_modules_and_record_modules
-- expect: accept
module ch13_modulesystem.ex42_recordmodules where

-- A record type also defines a module, holding its projections and
-- parameterised by a record value; it can be opened like any module.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

record Point : Set where
  constructor point
  field
    x y : Nat

origin : Point
origin = point 0 0

projected : Point.x origin ≡ 0
projected = refl

module P = Point origin

applied : P.y ≡ 0
applied = refl

openedSum : Point → Nat
openedSum p = x + y where open Point p
