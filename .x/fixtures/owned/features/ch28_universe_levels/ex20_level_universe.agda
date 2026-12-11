{-# OPTIONS --level-universe #-}
-- feature: universe_levels/level_universe
-- expect: accept
-- With --level-universe, levels live in `LevelUniv` and may depend on
-- other levels.
module ch28_universe_levels.ex20_level_universe where

open import Agda.Primitive

twice : Level → Level
twice l = l ⊔ l

U : (l : Level) → Set (lsuc (twice l))
U l = Set (twice l)
