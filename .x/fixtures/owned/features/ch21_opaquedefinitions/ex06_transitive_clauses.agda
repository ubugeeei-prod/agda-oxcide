-- feature: opaque_definitions/what_actually_unfolds
-- expect: accept
-- note: adapted from the Agda user manual (opaque-definitions), MIT license
module ch21_opaquedefinitions.ex06_transitive_clauses where

-- Unfolding is transitive: unfolding `y` brings in the set of `y`'s block,
-- which already unfolds `x`.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

opaque
  x : Nat
  x = 3

opaque
  unfolding x
  y : Nat
  y = 4 + x

opaque
  unfolding y
  _ : y ≡ 7
  _ = refl
