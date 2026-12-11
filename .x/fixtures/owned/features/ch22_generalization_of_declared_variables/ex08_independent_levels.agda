-- feature: generalization_of_declared_variables/nested_generalization
-- expect: accept
-- note: adapted from the Agda user manual (generalization-of-declared-variables), MIT license
module ch22_generalization_of_declared_variables.ex08_independent_levels where

-- Nested variables are local to each variable, so `A` and `B` are
-- generalized at independent levels.

open import Agda.Primitive
open import Agda.Builtin.Nat

variable
  ℓ : Level
  A : Set ℓ
  B : Set ℓ

_$_ : (A → B) → A → B
f $ x = f x

mixed : Set
mixed = (λ (_ : Nat) → Nat) $ 3
