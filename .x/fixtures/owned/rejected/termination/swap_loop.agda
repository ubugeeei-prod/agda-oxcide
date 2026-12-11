-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module swap_loop where

open import Agda.Builtin.Nat

swap : Nat → Nat → Nat
swap zero    y = y
swap (suc x) y = swap y (suc x)
