-- feature: datatypes/simple datatypes
-- expect: accept
-- note: adapted from the Agda user manual (data-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch08_datatypes.ex04_binary_trees where

-- Constructors may take several recursive arguments: non-empty binary
-- trees with numbers in the leaves.

open import Agda.Builtin.Nat

data BinTree : Set where
  leaf   : Nat → BinTree
  branch : BinTree → BinTree → BinTree

total : BinTree → Nat
total (leaf n)     = n
total (branch l r) = total l + total r
