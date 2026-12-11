-- feature: generalization_of_declared_variables/naming_of_nested_variables
-- expect: reject
-- agda-error: Not a valid named argument: A.ℓ = lzero
module ch22_generalization_of_declared_variables.ex13_reject_hierarchical_named_argument where

-- Hierarchical names such as `A.ℓ` cannot be used to give named
-- arguments.

open import Agda.Primitive
open import Agda.Builtin.Nat

variable
  ℓ : Level
  A : Set ℓ

id : A → A
id x = x

three : Nat
three = id {A.ℓ = lzero} 3
