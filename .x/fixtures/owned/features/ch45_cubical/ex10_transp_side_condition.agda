{-# OPTIONS --cubical #-}
-- feature: cubical/transport
-- expect: reject
-- agda-error: p i != A of type Set
module ch45_cubical.ex10_transp_side_condition where

-- `transp A i1` computes to the identity, so the type line must be
-- constant where `r = i1`. A line along an arbitrary path is not.

open import ch45_cubical.ex01_path_basics

coerce : {A B : Set} → A ≡ B → A → B
coerce p a = transp (λ i → p i) i1 a
