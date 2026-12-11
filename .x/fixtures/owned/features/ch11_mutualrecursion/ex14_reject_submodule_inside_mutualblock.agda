-- feature: mutualrecursion/old-style mutual blocks
-- expect: reject
-- agda-error: Module definitions in mutual blocks are not supported.
module ch11_mutualrecursion.ex14_reject_submodule_inside_mutualblock where

-- Module definitions with `module … where` are not supported in
-- old-style mutual blocks.

open import Agda.Builtin.Nat

mutual
  f : Nat
  f = 0

  module Inner where
    g : Nat
    g = 1
