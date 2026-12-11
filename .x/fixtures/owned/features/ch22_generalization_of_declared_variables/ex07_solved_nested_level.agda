-- feature: generalization_of_declared_variables/nested_generalization
-- expect: accept
-- note: adapted from the Agda user manual (generalization-of-declared-variables), MIT license
module ch22_generalization_of_declared_variables.ex07_solved_nested_level where

-- A nested variable is generalized only if it stays unsolved. In `pure`,
-- `F : Set → Set` fixes the level of `A` to zero, so no level is bound.

open import Agda.Primitive

variable
  ℓ : Level
  A : Set ℓ

postulate
  pure : {F : Set → Set} → A → F A

-- The only hidden arguments are A and F, in that order.
explicitOrder : {A : Set} {F : Set → Set} → A → F A
explicitOrder {A} {F} = pure {A} {F}
