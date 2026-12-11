-- feature: abstract_definitions/where_blocks
-- expect: accept
-- note: adapted from the Agda user manual (abstract-definitions), MIT license
module ch20_abstractdefinitions.ex16_whereblocks_sealed where

-- Definitions in the `where` block of an abstract definition are abstract
-- as well, so they see through their uncles' abstract definitions.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

module Where where
  abstract
    x : Nat
    x = 0
    y : Nat
    y = x
      where
      x≡y : x ≡ 0
      x≡y = refl
