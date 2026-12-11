-- feature: abstract_definitions/synopsis
-- expect: accept
module ch20_abstractdefinitions.ex01_reduces_inside_block where

-- Inside an `abstract` block, abstract definitions reduce while bodies are
-- checked, so `refl` proves `secret ≡ 0` there.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

abstract
  secret : Nat
  secret = 0

  secretIsZero : secret ≡ 0
  secretIsZero = refl

-- Outside, the lemma is the only way to learn the value.
usesLemma : secret ≡ 0
usesLemma = secretIsZero
