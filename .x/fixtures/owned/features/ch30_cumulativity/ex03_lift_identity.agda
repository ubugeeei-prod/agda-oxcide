{-# OPTIONS --cumulativity #-}
-- feature: cumulativity/basics
-- expect: accept
-- Lifting to a higher universe is the identity function.
-- note: adapted from the Agda user manual (cumulativity), MIT license
module ch30_cumulativity.ex03_lift_identity where

open import Agda.Primitive

lift : ∀ {a b} → Set a → Set (a ⊔ b)
lift x = x
