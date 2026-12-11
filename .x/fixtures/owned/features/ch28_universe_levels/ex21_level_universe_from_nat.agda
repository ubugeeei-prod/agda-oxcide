{-# OPTIONS --level-universe #-}
-- feature: universe_levels/level_universe
-- expect: reject
-- agda-error: funSort Set LevelUniv is not a valid sort
-- With --level-universe, a level cannot depend on a term that is not a
-- level.
-- note: adapted from the Agda user manual (universe-levels), MIT license
module ch28_universe_levels.ex21_level_universe_from_nat where

open import Agda.Primitive
open import Agda.Builtin.Nat

toLevel : Nat → Level
toLevel _ = lzero
