-- feature: generalization_of_declared_variables/nested_generalization
-- expect: accept
-- note: adapted from the Agda user manual (generalization-of-declared-variables), MIT license
module ch22_generalization_of_declared_variables.ex05_nested_generalization where

-- Generalizing `A : Set ℓ` also generalizes its level, so `id` is
-- universe polymorphic: `{A.ℓ : Level} {A : Set A.ℓ} → A → A`.

open import Agda.Primitive
open import Agda.Builtin.Nat

variable
  ℓ : Level
  A : Set ℓ

id : A → A
id x = x

atSet : Nat
atSet = id 3

atSet₁ : Set
atSet₁ = id Nat
