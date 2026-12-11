{-# OPTIONS --cubical-compatible #-}
-- feature: without_k/cubical_compatible
-- expect: reject
-- agda-error: [SplitError.UnificationStuck]
-- --cubical-compatible implies the --without-K restrictions.
module ch32_without_k.ex09_cubical_compatible where

open import Agda.Builtin.Equality

K : {A : Set} {x : A} (P : x ≡ x → Set) →
    P refl → (x≡x : x ≡ x) → P x≡x
K P p refl = p
