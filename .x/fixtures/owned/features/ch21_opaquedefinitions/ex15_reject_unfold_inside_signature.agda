-- feature: opaque_definitions/unfolding_in_types
-- expect: reject
-- agda-error: S should be a sort, but it isn't
-- note: adapted from the Agda user manual (opaque-definitions), MIT license
module ch21_opaquedefinitions.ex15_reject_unfold_inside_signature where

-- `unfolding` does not apply to type signatures, so `foo′ : S` cannot be
-- used as a type even in a block that unfolds it.

open import Agda.Builtin.Nat

opaque
  S : Set₁
  S = Set

  foo′ : S
  foo′ = Nat

opaque
  unfolding foo′

  bar′ : foo′
  bar′ = 123
