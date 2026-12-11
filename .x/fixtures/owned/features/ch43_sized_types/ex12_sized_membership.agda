{-# OPTIONS --sized-types #-}
-- feature: sized-types/coinduction
-- expect: accept
-- note: adapted from the Agda user manual (sized-types), MIT license
module ch43_sized_types.ex12_sized_membership where

-- A sized word can be tested only against a language defined at least
-- as deep as the word is long. Membership then computes by evaluation.

open import Agda.Builtin.Size
open import Agda.Builtin.Bool
open import Agda.Builtin.Equality
open import ch43_sized_types.ex07_bounded_size_list
open import ch43_sized_types.ex11_sized_languages

_∈_ : {i : Size} {A : Set} → List i A → Lang i A → Bool
[]      ∈ a = ν a
(x ∷ w) ∈ a = w ∈ δ a x

⟦_⟧ : {i : Size} → Bool → Lang i Bool
ν ⟦ _ ⟧ = false
δ ⟦ false ⟧ false = ε
δ ⟦ true  ⟧ true  = ε
δ ⟦ false ⟧ true  = ∅
δ ⟦ true  ⟧ false = ∅

bipBop : {i : Size} → Lang i Bool
bipBop = (⟦ true ⟧ · ⟦ false ⟧) *

accepted : (true ∷ false ∷ true ∷ false ∷ []) ∈ bipBop ≡ true
accepted = refl

rejected : (true ∷ true ∷ false ∷ []) ∈ bipBop ≡ false
rejected = refl
