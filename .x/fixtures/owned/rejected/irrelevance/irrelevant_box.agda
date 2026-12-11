-- Pinned Agda 2.8.0 rejects this module with [VariableIsIrrelevant].

module irrelevant_box where

open import Agda.Builtin.Nat

data Box : Set where
  box : .Nat → Box

unbox : Box → Nat
unbox (box n) = n
