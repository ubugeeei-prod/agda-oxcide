{-# OPTIONS --cubical #-}
-- feature: cubical/comp
-- expect: reject
-- agda-error: i != i0 of type I
module ch45_cubical.ex41_comp_forward_sides where

-- The sides of a `comp` are transported forwards from their own point
-- `i`, which the transport's formula records. A transport from `i0`
-- would be a different composition.

open import ch45_cubical.ex01_path_basics renaming (primComp to comp)

wrong : (A : I → Set) (r : I) (a : A i0) →
        comp A (λ i → λ { (r = i1) → transp (λ j → A (i ∧ j)) (~ i) a }) a
          ≡ hcomp (λ i → λ { (r = i1) →
                      transp (λ j → A (i ∨ j)) i0
                        (transp (λ j → A (i ∧ j)) (~ i) a) })
                  (transp A i0 a)
wrong A r a = refl
