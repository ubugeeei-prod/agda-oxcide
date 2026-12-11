{-# OPTIONS --type-in-type #-}
-- feature: universe_levels/type_in_type
-- expect: accept
-- --type-in-type disables universe level checking for the whole file.
module ch28_universe_levels.ex17_typeintype where

U : Set
U = Set

data V : Set where
  set : (X : Set) → (X → V) → V
