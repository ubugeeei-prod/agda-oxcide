{-# OPTIONS --cubical #-}
-- feature: cubical/hcomp
-- expect: accept
-- note: adapted from the Agda user manual (cubical), MIT license
module ch45_cubical.ex15_homogeneous_composition where

-- `hcomp u u0` fills the lid of an open box with base `u0` and sides `u`.
-- Binary path composition is one such lid, and `hfill` gives the inside
-- of the box, which proves that composing with `refl` is the identity.

open import ch45_cubical.ex01_path_basics
open import ch45_cubical.ex14_cubical_subtypes

compPath : {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
compPath {x = x} p q i = hcomp (λ { j (i = i0) → x
                                  ; j (i = i1) → q j })
                               (p i)

hfill : {A : Set} {φ : I} (u : (i : I) → Partial φ A)
        (u0 : A [ φ ↦ u i0 ]) (i : I) → A
hfill {φ = φ} u u0 i = hcomp (λ { j (φ = i1) → u (i ∧ j) 1=1
                                ; j (i = i0) → outS u0 })
                             (outS u0)

compPathRefl : {A : Set} {x y : A} (p : x ≡ y) → compPath p refl ≡ p
compPathRefl {x = x} {y = y} p j i = hfill (λ { _ (i = i0) → x
                                              ; _ (i = i1) → y })
                                           (inS (p i))
                                           (~ j)
