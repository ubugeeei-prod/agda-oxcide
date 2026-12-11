-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module loop where

open import Agda.Builtin.Nat

loop : Nat → Nat
loop n = loop n
