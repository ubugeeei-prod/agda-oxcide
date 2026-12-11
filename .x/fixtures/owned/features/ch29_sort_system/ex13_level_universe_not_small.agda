{-# OPTIONS --level-universe #-}
-- feature: sort_system/special_sorts
-- expect: reject
-- agda-error: Setω != Set₁
-- `funSort LevelUniv (Set a)` is `Setω`, so `Level → Set` is not `Set₁`
-- once levels live in their own universe.
module ch29_sort_system.ex13_level_universe_not_small where

open import Agda.Primitive

families : Set₁
families = Level → Set
