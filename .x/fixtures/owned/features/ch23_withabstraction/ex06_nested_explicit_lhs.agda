-- feature: with_abstraction/nested
-- expect: accept
-- With-abstractions nest; spelling out the left-hand side selects the
-- outer abstraction.
-- note: adapted from the Agda user manual (with-abstraction), MIT license
module ch23_withabstraction.ex06_nested_explicit_lhs where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

data Comparison : Set where
  equal greater less : Comparison

compare : Nat → Nat → Comparison
compare x y with x < y
... | false with y < x
...    | false = equal
...    | true  = greater
compare x y | true = less
