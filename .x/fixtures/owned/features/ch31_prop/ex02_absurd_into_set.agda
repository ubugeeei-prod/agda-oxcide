{-# OPTIONS --prop #-}
-- feature: prop/usage
-- expect: accept
-- From a data type in Prop into Set, the only allowed match is the absurd
-- pattern.
-- note: adapted from the Agda user manual (prop), MIT license
module ch31_prop.ex02_absurd_into_set where

data ⊥ : Prop where

absurd : (A : Set) → ⊥ → A
absurd A ()
