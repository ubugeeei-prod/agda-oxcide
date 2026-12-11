-- feature: termination_checking/structural_recursion
-- expect: accept
-- Applying a function argument taken from a constructor counts as a
-- structurally smaller call (infinitely branching trees).
module ch26_termination_checking.ex10_higher_order_argument where

open import Agda.Builtin.Nat

data Tree : Set where
  leaf : Tree
  node : (Nat → Tree) → Tree

left-depth : Tree → Nat
left-depth leaf     = zero
left-depth (node f) = suc (left-depth (f zero))
