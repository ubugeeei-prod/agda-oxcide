{-# OPTIONS --cubical #-}
-- feature: cubical/interval-and-paths
-- expect: accept
module ch45_cubical.ex02_de_morgan_laws where

-- The interval is a De Morgan algebra, and its laws hold definitionally.
-- Each path below reparametrises `p` and is checked by `refl`.

open import ch45_cubical.ex01_path_basics

module _ {A : Set} (p : I → A) where
  joinUnit : Path (I → A) (λ i → p (i0 ∨ i)) p
  joinUnit = refl

  meetAbsorb : Path (I → A) (λ i → p (i0 ∧ i)) (λ _ → p i0)
  meetAbsorb = refl

  involution : Path (I → A) (λ i → p (~ (~ i))) p
  involution = refl

  deMorgan : Path (I → I → A) (λ i j → p (~ (i ∨ j))) (λ i j → p (~ i ∧ ~ j))
  deMorgan = refl

  endpoints : Path A (p (~ i1)) (p i0)
  endpoints = refl
