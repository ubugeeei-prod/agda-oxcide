-- feature: positivity_checking/strictly_positive
-- expect: accept
-- A type may occur to the right of arrows in its constructors, including
-- under a function argument (an infinitely branching tree).
module ch27_positivity_checking.ex01_strictly_positive where

open import Agda.Builtin.Nat

data Tree : Set where
  leaf : Tree
  node : (Nat → Tree) → Tree

data Rose : Set where
  rose : Nat → (Nat → Rose) → Rose → Rose

depth-zero : Tree → Nat
depth-zero leaf     = zero
depth-zero (node f) = depth-zero (f zero)
