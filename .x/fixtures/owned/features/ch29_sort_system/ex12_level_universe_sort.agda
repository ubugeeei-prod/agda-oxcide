{-# OPTIONS --level-universe #-}
-- feature: sort_system/special_sorts
-- expect: accept
-- With --level-universe, `Level : LevelUniv`, and `LevelUniv : Set₁`;
-- a function from levels into `Set` lands in `Setω`.
module ch29_sort_system.ex12_level_universe_sort where

open import Agda.Primitive

level : LevelUniv
level = Level

level-universe : Set₁
level-universe = LevelUniv

families : Setω
families = Level → Set
