-- feature: foreign-function-interface/compile-data
-- expect: accept
-- note: adapted from the Agda user manual (foreign-function-interface), MIT license
module ch50_foreign_function_interface.ex03_datatype_mapping where

-- The `data` form of COMPILE maps each Agda constructor, in order, to a
-- Haskell constructor.

data Maybe (A : Set) : Set where
  nothing : Maybe A
  just    : A → Maybe A

{-# COMPILE GHC Maybe = data Maybe (Nothing | Just) #-}
