-- feature: abstract_definitions/synopsis
-- expect: reject
-- agda-error: secret != zero of type Nat
module ch20_abstractdefinitions.ex02_reject_reduction_outside where

-- Outside the block an abstract function behaves like a postulate: it
-- never matches, so `secret` does not reduce to `0`.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

abstract
  secret : Nat
  secret = 0

leaks : secret ≡ 0
leaks = refl
