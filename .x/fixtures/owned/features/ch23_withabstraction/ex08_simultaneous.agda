-- feature: with_abstraction/simultaneous
-- expect: accept
-- Several terms may be abstracted at once, separated by vertical bars.
-- note: adapted from the Agda user manual (with-abstraction), MIT license
module ch23_withabstraction.ex08_simultaneous where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

data Comparison : Set where
  equal greater less : Comparison

compare : Nat → Nat → Comparison
compare x y with x < y | y < x
... | true  | _     = less
... | _     | true  = greater
... | false | false = equal
