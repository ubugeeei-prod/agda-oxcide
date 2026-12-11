-- feature: opaque_definitions/what_actually_unfolds
-- expect: accept
-- note: adapted from the Agda user manual (opaque-definitions), MIT license
module ch21_opaquedefinitions.ex09_clause_without_layout where

-- `unfolding` opens no layout block, so a name on the next line still
-- belongs to the same clause.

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
  unfolding x
    y
  unfolding z

  _ : x + y + z ≡ 12
  _ = refl
