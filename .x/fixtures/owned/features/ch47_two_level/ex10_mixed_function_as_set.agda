{-# OPTIONS --two-level #-}
-- feature: two-level/function-types
-- expect: reject
-- agda-error: SSet != Set
module ch47_two_level.ex10_mixed_function_as_set where

-- A function into an outer type is not an inner type.

Mixed : Set → SSet → Set
Mixed A B = A → B
