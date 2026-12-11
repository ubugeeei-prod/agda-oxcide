-- feature: abstract_definitions/scope_of_abstraction
-- expect: reject
-- agda-error: Left.y != zero of type Nat
module ch20_abstractdefinitions.ex13_reject_sibling_modules where

-- Sibling modules cannot see through each other's abstract definitions.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

module Left where
  abstract
    y : Nat
    y = 0

module Right where
  abstract
    y-is-0 : Left.y ≡ 0
    y-is-0 = refl
