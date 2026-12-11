-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module ping_pong where

open import Agda.Builtin.Nat

bounce : Nat → Nat → Nat
bounce (suc x) zero    = bounce x (suc zero)
bounce x       (suc y) = bounce (suc x) y
bounce zero    zero    = zero
