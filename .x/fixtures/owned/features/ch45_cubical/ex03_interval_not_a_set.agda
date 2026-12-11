{-# OPTIONS --cubical #-}
-- feature: cubical/interval-and-paths
-- expect: reject
-- agda-error: IUniv != Set
module ch45_cubical.ex03_interval_not_a_set where

-- The interval lives in its own sort `IUniv`, not in `Set`, because it
-- supports neither transport nor composition.

open import ch45_cubical.ex01_path_basics

Interval : Set
Interval = I
