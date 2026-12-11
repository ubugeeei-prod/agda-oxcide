{-# OPTIONS --erasure #-}
-- feature: runtime_irrelevance/erased_types
-- expect: reject
-- agda-error: [DefinitionIsErased]
-- An erased type can only be used in erased positions; its constructors
-- are erased, so no run-time value can be built.
module ch35_runtime_irrelevance.ex13_erased_type_used where

data @0 D : Set where
  c : D

make : D
make = c
