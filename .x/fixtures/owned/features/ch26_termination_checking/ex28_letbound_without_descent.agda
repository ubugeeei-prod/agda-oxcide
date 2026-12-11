-- feature: termination_checking/where_blocks
-- expect: reject
-- agda-error: [TerminationIssue]
-- Substituting the let binding shows a call on `suc n` itself.
module ch26_termination_checking.ex28_letbound_without_descent where

open import Agda.Builtin.Nat

g : Nat → Nat
g zero = zero
g (suc n) = let m = suc n in g m
