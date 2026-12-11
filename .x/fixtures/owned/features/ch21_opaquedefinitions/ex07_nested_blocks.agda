-- feature: opaque_definitions/what_actually_unfolds
-- expect: accept
-- note: adapted from the Agda user manual (opaque-definitions), MIT license
module ch21_opaquedefinitions.ex07_nested_blocks where

-- A nested block unfolds the names of its parent block, and the nested
-- block does not split its parent: `x` and `z` stay in one block.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

opaque
  x : Nat
  x = 3

  opaque
    y : Nat
    y = 4

    _ : x ≡ 3
    _ = refl

  z : Nat
  z = 5

opaque
  unfolding y
  _ : z ≡ 5
  _ = refl
