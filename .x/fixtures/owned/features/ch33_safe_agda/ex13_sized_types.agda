{-# OPTIONS --safe --sized-types #-}
-- feature: safe_agda/sized_types
-- expect: reject
-- agda-error: --sized-types
-- --sized-types lacks checks that rule out inconsistent uses of sizes.
module ch33_safe_agda.ex13_sized_types where

data Unit : Set where
  unit : Unit
