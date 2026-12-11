-- feature: termination_checking/where_blocks
-- expect: accept
-- A let binding is substituted into its body, so the call through the
-- where-function receives the smaller `n`.
module ch26_termination_checking.ex27_letbound_through_helper where

open import Agda.Builtin.Nat

g : Nat → Nat
g zero = zero
g (suc n) = let m = n in h m
  where
  h : Nat → Nat
  h k = g k
