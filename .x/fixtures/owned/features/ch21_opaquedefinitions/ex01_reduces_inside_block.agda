-- feature: opaque_definitions/overview
-- expect: accept
module ch21_opaquedefinitions.ex01_reduces_inside_block where

-- An opaque definition unfolds inside its own `opaque` block.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

opaque
  x : Nat
  x = 3

  x-is-3 : x ≡ 3
  x-is-3 = refl
