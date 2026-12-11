-- feature: function_types/non-dependent functions
-- expect: accept
module ch03_function_types.ex01_non_dependent_arrow where

-- A non-dependent function type is written `A → B`. The arrow associates
-- to the right, so `Nat → Nat → Nat` takes two numbers.

open import Agda.Builtin.Nat

add : Nat → Nat → Nat
add = _+_

add-ascii : Nat -> Nat -> Nat
add-ascii = add
