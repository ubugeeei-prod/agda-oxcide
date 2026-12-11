-- feature: foreign-function-interface/compile-code
-- expect: accept
module ch50_foreign_function_interface.ex07_compiled_definition where

-- A defined function may also have a COMPILE pragma. Type checking still
-- uses the Agda definition. Nothing checks that the two agree.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

double : Nat → Nat
double n = n + n

{-# COMPILE GHC double = \ n -> 2 * n #-}

doubleThree : double 3 ≡ 6
doubleThree = refl
