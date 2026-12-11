-- feature: mutualrecursion/old-style mutual blocks
-- expect: reject
-- agda-error: Termination checking failed for the following functions:
module ch11_mutualrecursion.ex15_reject_mutually_non_terminating where

-- Mutually recursive functions are termination checked together: here
-- neither call decreases its argument.

open import Agda.Builtin.Nat

ping : Nat → Nat
pong : Nat → Nat

ping n = pong n
pong n = ping n
