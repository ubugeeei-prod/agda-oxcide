{-# OPTIONS --cubical #-}
-- feature: cubical/transport
-- expect: reject
-- agda-error: transp must be fully applied
module ch45_cubical.ex32_transp_not_fully_applied where

-- `transp` is checked at its applications, where its side condition is
-- known. It cannot be used without its line and formula.

open import ch45_cubical.ex01_path_basics

move : ∀ {ℓ : I → Level} (A : (i : I) → Set (ℓ i)) → I → A i0 → A i1
move = transp
