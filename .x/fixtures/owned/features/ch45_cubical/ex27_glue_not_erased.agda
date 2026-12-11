{-# OPTIONS --erased-cubical --erasure #-}
-- feature: cubical/erased-cubical
-- expect: reject
-- agda-error: Identifier primGlue is declared erased, so it cannot be used here
module ch45_cubical.ex27_glue_not_erased where

-- The same map without the erasure annotation is rejected.

open import Agda.Primitive.Cubical renaming (primINeg to ~_)
open import Agda.Builtin.Sigma
open import Agda.Builtin.Cubical.Path
open import Agda.Builtin.Cubical.Glue using (_≃_; primGlue; pathToEquiv)

ua : {A B : Set} → A ≃ B → A ≡ B
ua {A} {B} e i = primGlue B (λ { (i = i0) → A ; (i = i1) → B })
                            (λ { (i = i0) → e ; (i = i1) → pathToEquiv (λ _ → B) })
