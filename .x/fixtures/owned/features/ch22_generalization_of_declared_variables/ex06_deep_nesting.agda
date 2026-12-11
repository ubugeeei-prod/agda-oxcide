-- feature: generalization_of_declared_variables/nested_generalization
-- expect: accept
-- note: adapted from the Agda user manual (generalization-of-declared-variables), MIT license
module ch22_generalization_of_declared_variables.ex06_deep_nesting where

-- Nesting can be arbitrarily deep: `x : A` with `A : Set ℓ` gives
-- `refl′ : {x.A.ℓ : Level} {x.A : Set x.A.ℓ} {x : x.A} → x ≡ x`.

open import Agda.Primitive
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

variable
  ℓ : Level
  A : Set ℓ
  x : A

refl′ : x ≡ x
refl′ = refl

onNat : 3 ≡ 3
onNat = refl′
