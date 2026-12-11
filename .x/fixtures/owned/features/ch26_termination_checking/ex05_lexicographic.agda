-- feature: termination_checking/structural_recursion
-- expect: accept
-- Arguments may decrease lexicographically: either the first decreases, or
-- it stays the same and the second decreases.
module ch26_termination_checking.ex05_lexicographic where

open import Agda.Builtin.Nat

ack : Nat → Nat → Nat
ack zero    m       = suc m
ack (suc n) zero    = ack n (suc zero)
ack (suc n) (suc m) = ack n (ack (suc n) m)
