{-# OPTIONS --cubical #-}
-- feature: cubical/higher-inductive-types
-- expect: accept
-- note: adapted from the Agda user manual (cubical), MIT license
module ch45_cubical.ex18_circle_and_torus where

-- Higher inductive types have path constructors. Functions out of them
-- give a case for every constructor, and they compute on all of them.

open import Agda.Builtin.Sigma
open import ch45_cubical.ex01_path_basics

data S¹ : Set where
  base : S¹
  loop : base ≡ base

data Torus : Set where
  point  : Torus
  line1  : point ≡ point
  line2  : point ≡ point
  square : PathP (λ i → line1 i ≡ line1 i) line2 line2

t2c : Torus → Σ S¹ (λ _ → S¹)
t2c point        = base , base
t2c (line1 i)    = loop i , base
t2c (line2 j)    = base , loop j
t2c (square i j) = loop i , loop j

c2t : Σ S¹ (λ _ → S¹) → Torus
c2t (base   , base)   = point
c2t (loop i , base)   = line1 i
c2t (base   , loop j) = line2 j
c2t (loop i , loop j) = square i j

c2t-t2c : (t : Torus) → c2t (t2c t) ≡ t
c2t-t2c point        = refl
c2t-t2c (line1 _)    = refl
c2t-t2c (line2 _)    = refl
c2t-t2c (square _ _) = refl
