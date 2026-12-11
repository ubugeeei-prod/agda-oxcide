{-# OPTIONS --irrelevant-projections #-}
-- feature: modalities/positional
-- expect: accept
-- In a positional system with boxed unboxings, a definition `@irr B` is
-- checked in a context divided by `irr`, so it may use `@irr A`.
-- note: adapted from the Agda user manual (modalities), MIT license
module ch36_modalities.ex04_positional_projections_on where

module M (@irr A : Set) where
  @irr B : Set
  B = A
