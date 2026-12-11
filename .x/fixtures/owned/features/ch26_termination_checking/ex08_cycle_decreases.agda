-- feature: termination_checking/mutual_recursion
-- expect: accept
-- Calls between mutually defined functions are combined; here the argument
-- decreases on every round trip.
module ch26_termination_checking.ex08_cycle_decreases where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

even : Nat → Bool
odd  : Nat → Bool

even zero    = true
even (suc n) = odd n

odd zero    = false
odd (suc n) = even n
