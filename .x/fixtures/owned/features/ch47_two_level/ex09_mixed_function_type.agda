{-# OPTIONS --two-level #-}
-- feature: two-level/function-types
-- expect: accept
module ch47_two_level.ex09_mixed_function_type where

-- A function type lives in `Set` only when its domain and codomain do.
-- With an outer side it lives in `SSet`.

Inner : Set → Set → Set
Inner A B = A → B

Mixed : Set → SSet → SSet
Mixed A B = A → B
