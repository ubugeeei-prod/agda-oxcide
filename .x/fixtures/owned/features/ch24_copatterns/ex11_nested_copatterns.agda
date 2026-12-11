-- feature: copatterns/nested
-- expect: accept
-- Copatterns nest: a field of a field is defined by applying both
-- projections on the left.
module ch24_copatterns.ex11_nested_copatterns where

open import Agda.Builtin.Nat

record Point : Set where
  field
    x y : Nat

record Segment : Set where
  field
    from to : Point

open Point
open Segment

unit : Segment
x (from unit) = 0
y (from unit) = 0
x (to unit)   = 1
y (to unit)   = 0
