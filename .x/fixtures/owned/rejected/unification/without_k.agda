-- Pinned Agda 2.8.0 rejects this module with [SplitError.UnificationStuck].

{-# OPTIONS --without-K #-}

module without_k where

open import Agda.Builtin.Equality

K : {A : Set} {x : A} (p : x ≡ x) → p ≡ refl
K refl = refl
