-- feature: positivity_checking/mutual_blocks
-- expect: accept
-- An inductive-recursive universe: `U` occurs only strictly positively, and
-- the decoding function `El` may appear to the left of arrows.
module ch27_positivity_checking.ex15_induction_recursion where

open import Agda.Builtin.Nat

data U : Set
El : U → Set

data U where
  nat : U
  pi  : (a : U) → (El a → U) → U

El nat      = Nat
El (pi a b) = (x : El a) → El (b x)
