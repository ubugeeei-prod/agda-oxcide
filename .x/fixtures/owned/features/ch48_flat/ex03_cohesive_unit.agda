{-# OPTIONS --cohesion #-}
-- feature: flat/modality
-- expect: reject
-- agda-error: Variable x is declared Squash so it cannot be used here
module ch48_flat.ex03_cohesive_unit where

-- A crisp argument may use only crisp variables. An ordinary `x` is
-- unavailable there, so `A → ♭ A` is not definable.

open import ch48_flat.ex01_flat_modality

unit : {@♭ A : Set} → A → ♭ A
unit x = con x
