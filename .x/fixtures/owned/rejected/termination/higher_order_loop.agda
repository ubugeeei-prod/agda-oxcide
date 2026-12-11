-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module higher_order_loop where

open import Agda.Builtin.Nat

apply : (Nat → Nat) → Nat → Nat
apply f n = f n

spin : Nat → Nat
spin n = apply spin n
