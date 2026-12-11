-- feature: core_language/internal syntax
-- expect: reject
-- agda-error: Termination checking failed for the following functions:
module ch02_core_language.ex19_reject_non_terminating where

-- The safety checks include termination checking: `loop` calls itself on
-- an argument that does not get smaller.

open import Agda.Builtin.Nat

loop : Nat → Nat
loop n = loop (suc n)
