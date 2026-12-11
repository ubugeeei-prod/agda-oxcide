-- feature: function_definitions/introduction
-- expect: accept
module ch07_function_definitions.ex02_recursive_definition where

-- A function may call itself recursively on structurally smaller
-- arguments.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

double : Nat → Nat
double zero    = zero
double (suc n) = suc (suc (double n))

six : double 3 ≡ 6
six = refl
