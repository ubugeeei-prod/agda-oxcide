-- feature: with_abstraction/pattern_repetition
-- expect: accept
-- A parent pattern may also be replaced by a variable, bound to the value
-- of the original pattern.
module ch23_withabstraction.ex15_name_repetition where

open import Agda.Builtin.List
open import Agda.Builtin.Nat

f : List Nat → List Nat
f [] = []
f (x ∷ xs) with f xs
f xs0 | r = xs0
