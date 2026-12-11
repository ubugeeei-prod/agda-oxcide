-- feature: termination_checking/structural_recursion
-- expect: accept
-- A recursive call may use any strict subterm of the matched argument,
-- not only the immediate one.
module ch26_termination_checking.ex04_structural_subterm where

open import Agda.Builtin.Nat

fib : Nat → Nat
fib zero          = zero
fib (suc zero)    = suc zero
fib (suc (suc n)) = fib n + fib (suc n)
