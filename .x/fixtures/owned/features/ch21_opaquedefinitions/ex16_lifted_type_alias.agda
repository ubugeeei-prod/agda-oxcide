-- feature: opaque_definitions/unfolding_in_types
-- expect: accept
-- note: adapted from the Agda user manual (opaque-definitions), MIT license
module ch21_opaquedefinitions.ex16_lifted_type_alias where

-- The workaround: an auxiliary definition whose type is manifestly a sort
-- can be used in signatures.

open import Agda.Builtin.Nat

opaque
  S : Set₁
  S = Set

  foo′ : S
  foo′ = Nat

opaque
  unfolding foo′

  ty′ : Set
  ty′ = foo′

  bar′ : ty′
  bar′ = 123
