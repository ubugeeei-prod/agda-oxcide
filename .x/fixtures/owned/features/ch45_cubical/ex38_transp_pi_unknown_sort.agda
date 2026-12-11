{-# OPTIONS --cubical #-}
-- feature: cubical/transport
-- expect: accept
module ch45_cubical.ex38_transp_pi_unknown_sort where

-- Along a function type, transport moves the argument backwards along the
-- domain and the result forwards along the codomain, also when the domain
-- is a variable line. The inner transport is at the domain's level, below
-- the level of the function type.

open import ch45_cubical.ex01_path_basics

module _ (A : I → Set) (B : Set₁) (f : A i0 → B) (u : A i1) where
  pi : transp (λ i → A i → B) i0 f u
     ≡ transp (λ _ → B) i0 (f (transp (λ j → A (~ j)) i0 u))
  pi = refl
