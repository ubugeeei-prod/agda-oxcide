-- feature: mutualrecursion/forward declaration
-- expect: accept
-- note: adapted from the Agda user manual (mutual-recursion.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch11_mutualrecursion.ex05_forward_declared_datatype where

-- A datatype is declared without `where` and defined later without a
-- type signature.

open import Agda.Builtin.Nat

data Vec (A : Set) : Nat → Set

data Vec A where
  []   : Vec A zero
  _::_ : {n : Nat} → A → Vec A n → Vec A (suc n)
