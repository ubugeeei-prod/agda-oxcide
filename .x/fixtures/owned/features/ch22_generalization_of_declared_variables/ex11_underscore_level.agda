-- feature: generalization_of_declared_variables/unsolved_metavariables
-- expect: accept
module ch22_generalization_of_declared_variables.ex11_underscore_level where

-- In a `variable` block, every unsolved meta becomes a nested variable:
-- `A : Set _` behaves like `A : Set ℓ`.

open import Agda.Builtin.Nat

variable
  A : Set _

id : A → A
id x = x

atSet₁ : Set
atSet₁ = id Nat
