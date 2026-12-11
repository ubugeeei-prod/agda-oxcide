-- feature: abstract_definitions/scope_of_abstraction
-- expect: accept
-- note: adapted from the Agda user manual (abstract-definitions), MIT license
module ch20_abstractdefinitions.ex15_block_stops_at_modules where

-- The reach of `abstract` does not extend into modules: `Child.y` is an
-- ordinary definition that reduces everywhere.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

module Parent where
  abstract
    module Child where
      y : Nat
      y = 0
    x : Nat
    x = 0  -- to avoid a useless abstract block

  y-is-0 : Child.y ≡ 0
  y-is-0 = refl
