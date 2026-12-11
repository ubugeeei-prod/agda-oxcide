-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms]:
-- i2 != i1 of type C 0.

{-# OPTIONS --safe --without-K #-}

module irrelevant_solved_goal where

-- Conversion solves the irrelevant instance argument of [foo] with the
-- witness [i2] of [b]'s type. Instance search still runs, takes the first
-- candidate [i1] for the irrelevant goal, and compares it with [i2].

open import Agda.Builtin.Nat using (Nat)

record Box (A : Set) .(x : A) : Set where
  constructor box

data C : Nat → Set where
  instance i1 i2 : C 0

foo : .{{c : C 0}} → Box (C 0) c → Nat
foo _ = 0

bar : Box (C 0) i2 → Nat
bar b = foo b
