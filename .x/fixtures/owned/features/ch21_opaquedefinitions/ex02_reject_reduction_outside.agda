-- feature: opaque_definitions/overview
-- expect: reject
-- agda-error: x != 3 of type Nat
module ch21_opaquedefinitions.ex02_reject_reduction_outside where

-- Outside opaque blocks, an opaque definition behaves like a postulate.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

opaque
  x : Nat
  x = 3

leaks : x ≡ 3
leaks = refl
