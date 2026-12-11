-- feature: abstract_definitions/scope
-- expect: accept
module ch20_abstractdefinitions.ex19_submodule_sees_through where

-- The abstract definitions of a submodule in the same file unfold the
-- abstract definitions of the modules around it. A separate file named as
-- a child module is no submodule.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

abstract
  secret : Nat
  secret = 1

module Child where
  abstract
    peek : secret ≡ 1
    peek = refl
