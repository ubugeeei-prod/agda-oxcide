-- feature: abstract_definitions/scope_of_abstraction
-- expect: accept
-- note: adapted from the Agda user manual (abstract-definitions), MIT license
module ch20_abstractdefinitions.ex11_child_sees_parent where

-- When checking an abstract definition in a child module, the abstract
-- definitions of the parent module are transparent.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

module M1 where
  abstract
    x : Nat
    x = 0

  module M2 where
    abstract
      x-is-0 : x ≡ 0
      x-is-0 = refl
