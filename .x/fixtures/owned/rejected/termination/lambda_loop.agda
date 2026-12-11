-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module lambda_loop where

open import Agda.Builtin.Nat

spin : Nat → Nat
spin = λ n → spin n
