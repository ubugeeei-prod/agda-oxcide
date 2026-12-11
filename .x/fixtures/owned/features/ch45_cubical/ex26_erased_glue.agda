{-# OPTIONS --erased-cubical --erasure #-}
-- feature: cubical/erased-cubical
-- expect: accept
module ch45_cubical.ex26_erased_glue where

-- Under --erased-cubical, Glue may be used only in erased positions.
-- An erased univalence map is fine.

open import Agda.Primitive.Cubical renaming (primINeg to ~_)
open import Agda.Builtin.Sigma
open import Agda.Builtin.Cubical.Path
open import Agda.Builtin.Cubical.Glue using (_≃_; primGlue; pathToEquiv)

@0 ua : {A B : Set} → A ≃ B → A ≡ B
ua {A} {B} e i = primGlue B (λ { (i = i0) → A ; (i = i1) → B })
                            (λ { (i = i0) → e ; (i = i1) → pathToEquiv (λ _ → B) })
