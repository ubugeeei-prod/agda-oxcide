{-# OPTIONS --cubical #-}
-- feature: cubical/partial-elements
-- expect: reject
-- agda-error: u _ != w _ of type Nat
module ch45_cubical.ex46_partial_union_sides where

-- Only the proof is irrelevant: a union of two different partial
-- elements differs from one with another left side.

open import Agda.Builtin.Nat
open import ch45_cubical.ex01_path_basics

swapped : (i : I) (u w : Partial i Nat) (v : Partial (~ i) Nat)
          (o o′ : IsOne (i ∨ ~ i)) →
          primPOr i (~ i) u v o ≡ primPOr i (~ i) w v o′
swapped i u w v o o′ = refl
