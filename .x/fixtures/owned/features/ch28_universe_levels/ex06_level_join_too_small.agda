-- feature: universe_levels/level_arithmetic
-- expect: reject
-- agda-error: [ConstructorDoesNotFitInData]
-- Declaring the product at the left level only is too small when the
-- right component is larger.
module ch28_universe_levels.ex06_level_join_too_small where

open import Agda.Primitive

data _×_ {n m : Level} (A : Set n) (B : Set m) : Set n where
  _,_ : A → B → A × B
