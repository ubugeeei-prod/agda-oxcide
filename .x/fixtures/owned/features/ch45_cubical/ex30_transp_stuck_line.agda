{-# OPTIONS --cubical #-}
-- feature: cubical/transport
-- expect: reject
-- agda-error: transp (λ _ → A) i0 a != a of type A
module ch45_cubical.ex30_transp_stuck_line where

-- Transport along a constant line computes only for the type formers that
-- have a rule. Along a variable type it stays stuck, so `transport refl`
-- is the identity only up to a path.

open import ch45_cubical.ex01_path_basics

stuck : {A : Set} (a : A) → transp (λ _ → A) i0 a ≡ a
stuck a = refl
