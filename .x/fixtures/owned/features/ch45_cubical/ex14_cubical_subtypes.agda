{-# OPTIONS --cubical #-}
-- feature: cubical/partial-elements
-- expect: accept
-- note: adapted from the Agda user manual (cubical), MIT license
module ch45_cubical.ex14_cubical_subtypes where

-- `A [ φ ↦ u ]` is the type of elements of `A` that agree with `u` on `φ`.
-- `inS` and `outS` move in and out, and the round trip computes.

open import Agda.Builtin.Cubical.Sub public renaming (primSubOut to outS)
open import ch45_cubical.ex01_path_basics

_[_↦_] : {ℓ : Level} (A : Set ℓ) (φ : I) (u : Partial φ A) → SSet ℓ
A [ φ ↦ u ] = Sub A φ u

roundTrip : {A : Set} {φ : I} (a : A) → outS {φ = φ} (inS a) ≡ a
roundTrip a = refl

onTheFace : {A : Set} {u : Partial i1 A} (a : A [ i1 ↦ u ]) → outS a ≡ u 1=1
onTheFace a = refl
