-- feature: opaque_definitions/what_actually_unfolds
-- expect: reject
-- agda-error: x != 3 of type Nat
-- note: adapted from the Agda user manual (opaque-definitions), MIT license
module ch21_opaquedefinitions.ex03_reject_block_without_clause where

-- Unlike abstract blocks, opaque blocks are not grouped per module: a
-- second block in the same module unfolds nothing without a clause.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

opaque
  x : Nat
  x = 3

opaque
  _ : x ≡ 3
  _ = refl
