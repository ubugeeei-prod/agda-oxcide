{-# OPTIONS --cubical #-}
-- feature: cubical/hcomp
-- expect: reject
-- agda-error: a != q (i1 ∧ i₁) of type A
module ch45_cubical.ex53_hcomp_sides_differ_on_face where

-- Compositions whose sides differ where their formula holds are
-- different.

open import ch45_cubical.ex01_path_basics

sides : (A : Set) (a b : A) (q : a ≡ b) (i : I) →
        hcomp {A = A} {φ = i} (λ j → λ { (i = i1) → a }) a
          ≡ hcomp {φ = i} (λ j _ → q (i ∧ j)) a
sides A a b q i = refl
