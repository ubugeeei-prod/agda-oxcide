{-# OPTIONS --no-require-unique-meta-solutions #-}
-- feature: pragmas/injective_for_inference
-- expect: accept
-- INJECTIVE_FOR_INFERENCE lets inference solve `reverse ?l = reverse []`
-- by `?l := []`, a local form of lossy unification.
-- The option --no-require-unique-meta-solutions must be active where the
-- function is used.
-- note: adapted from the Agda user manual (pragmas), MIT license
module ch41_pragmas.ex05_injective_for_inference where

open import Agda.Builtin.Equality
open import Agda.Builtin.List

module _ {A : Set} where
  _++_ : List A → List A → List A
  []       ++ ys = ys
  (x ∷ xs) ++ ys = x ∷ (xs ++ ys)

  reverse : List A → List A
  reverse []      = []
  reverse (x ∷ l) = reverse l ++ (x ∷ [])

  {-# INJECTIVE_FOR_INFERENCE reverse #-}

  reverse-≡ : {l l′ : List A} → reverse l ≡ reverse l′ → reverse l ≡ reverse l′
  reverse-≡ h = h

  []≡[] : {l l′ : List A} → [] ≡ []
  []≡[] = reverse-≡ (refl {x = reverse []})
