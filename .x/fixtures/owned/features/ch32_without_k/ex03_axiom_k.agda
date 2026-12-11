{-# OPTIONS --without-K #-}
-- feature: without_k/pattern_matching
-- expect: reject
-- agda-error: [SplitError.UnificationStuck]
-- Matching `refl` on `x ≡ x` needs the deletion rule `x = x`, which
-- --without-K forbids, so K is not definable.
-- note: adapted from the Agda user manual (without-k), MIT license
module ch32_without_k.ex03_axiom_k where

open import Agda.Builtin.Equality

K : {A : Set} {x : A} (P : x ≡ x → Set) →
    P refl → (x≡x : x ≡ x) → P x≡x
K P p refl = p
