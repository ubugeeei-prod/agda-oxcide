-- feature: universe_levels/hierarchy
-- expect: reject
-- agda-error: Set₁ != Set
-- `Set : Set₁`, not `Set : Set`; the hierarchy prevents the paradox that
-- follows from `Set : Set`.
module ch28_universe_levels.ex02_set_not_small where

U : Set
U = Set
