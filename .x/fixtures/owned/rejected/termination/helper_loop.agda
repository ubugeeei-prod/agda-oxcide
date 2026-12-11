-- Pinned Agda 2.8.0 rejects this module with [TerminationIssue].

module helper_loop where

open import Agda.Builtin.Nat

outer : Nat → Nat
outer n = helper n
  where
    helper : Nat → Nat
    helper m = outer m
