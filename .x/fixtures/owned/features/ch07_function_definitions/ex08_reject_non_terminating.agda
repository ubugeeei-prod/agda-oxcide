-- feature: function_definitions/general form
-- expect: reject
-- agda-error: Termination checking failed for the following functions:
module ch07_function_definitions.ex08_reject_non_terminating where

-- The function must terminate on every input: here the recursive call is
-- on the same argument.

open import Agda.Builtin.Nat

spin : Nat → Nat
spin zero    = zero
spin (suc n) = spin (suc n)
