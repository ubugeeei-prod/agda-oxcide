-- feature: opaque_definitions/what_actually_unfolds
-- expect: accept
-- note: adapted from the Agda user manual (opaque-definitions), MIT license
module ch21_opaquedefinitions.ex08_multiple_clauses where

-- A block may have several `unfolding` clauses, each naming one or more
-- functions separated by spaces.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

opaque
  x : Nat
  x = 3

opaque
  y : Nat
  y = 4

opaque
  z : Nat
  z = 5

opaque
  unfolding x y
  unfolding z

  _ : x + y + z ≡ 12
  _ = refl
