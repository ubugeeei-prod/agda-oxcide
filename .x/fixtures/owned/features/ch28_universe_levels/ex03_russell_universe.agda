-- feature: universe_levels/hierarchy
-- expect: reject
-- agda-error: [ConstructorDoesNotFitInData]
-- note: A universe of all small types that is itself small is the start of
-- note: Russell's paradox; a constructor taking `Set` cannot live in `Set`.
module ch28_universe_levels.ex03_russell_universe where

data V : Set where
  set : (X : Set) → (X → V) → V
