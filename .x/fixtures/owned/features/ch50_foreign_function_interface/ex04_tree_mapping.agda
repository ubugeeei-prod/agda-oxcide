-- feature: foreign-function-interface/compile-data
-- expect: accept
-- note: adapted from the Agda user manual (foreign-function-interface), MIT license
module ch50_foreign_function_interface.ex04_tree_mapping where

-- The `data` form also maps an Agda record type through its constructor.

open import Agda.Builtin.List

{-# FOREIGN GHC import Data.Tree #-}

record Tree (A : Set) : Set where
  inductive
  constructor node
  field
    rootLabel : A
    subForest : List (Tree A)

{-# COMPILE GHC Tree = data Tree (Node) #-}
