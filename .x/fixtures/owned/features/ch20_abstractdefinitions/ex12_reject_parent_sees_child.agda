-- feature: abstract_definitions/scope_of_abstraction
-- expect: reject
-- agda-error: Child.y != zero of type Nat
module ch20_abstractdefinitions.ex12_reject_parent_sees_child where

-- A parent module cannot see into the abstract definitions of a child.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

module Parent where
  module Child where
    abstract
      y : Nat
      y = 0

  abstract
    y-is-0 : Child.y ≡ 0
    y-is-0 = refl
