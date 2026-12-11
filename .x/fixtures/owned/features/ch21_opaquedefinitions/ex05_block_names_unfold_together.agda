-- feature: opaque_definitions/what_actually_unfolds
-- expect: accept
-- note: adapted from the Agda user manual (opaque-definitions), MIT license
module ch21_opaquedefinitions.ex05_block_names_unfold_together where

-- Unfolding sets belong to blocks: asking for `x` also unfolds `y`, which
-- was defined in the same block.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

opaque
  x : Nat
  y : Nat

  x = 3
  y = 4

opaque
  unfolding x

  _ : y ≡ 4
  _ = refl
