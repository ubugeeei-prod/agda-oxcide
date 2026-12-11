-- feature: mutualrecursion/forward declaration
-- expect: reject
-- agda-error: Multiple definitions of Colour. Previous definition at
module ch11_mutualrecursion.ex10_reject_second_constructors_block where

-- Outside an interleaved mutual block, a datatype has only one
-- `data … where` block.

data Colour : Set

data Colour where
  red : Colour

data Colour where
  green : Colour
