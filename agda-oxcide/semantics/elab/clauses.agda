{-# OPTIONS --safe --without-K #-}

module clauses where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

private
  variable
    A : Set

-- A case tree addresses the arguments and constructor fields it has bound by
-- slot. The environment is a list with the newest slot first; a split puts a
-- constructor's fields in front of it.

infixr 5 _++_

_++_ : List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

size : List A → ℕ
size [] = 0
size (_ ∷ xs) = suc (size xs)

infix 5 _⟨_⟩

_⟨_⟩ : List A → ℕ → Maybe A
[] ⟨ i ⟩ = nothing
(x ∷ xs) ⟨ zero ⟩ = just x
(x ∷ xs) ⟨ suc i ⟩ = xs ⟨ i ⟩

-- The fields of the matched constructor are found in front …
fields-first : ∀ (fs ρ : List A) i v → fs ⟨ i ⟩ ≡ just v → (fs ++ ρ) ⟨ i ⟩ ≡ just v
fields-first (f ∷ fs) ρ zero v p = p
fields-first (f ∷ fs) ρ (suc i) v p = fields-first fs ρ i v p

-- … and every slot bound earlier is where it was, shifted by their number:
-- a leaf's body can still name every variable bound on the way to it.
earlier-shifted : ∀ (fs ρ : List A) i → (fs ++ ρ) ⟨ size fs + i ⟩ ≡ ρ ⟨ i ⟩
earlier-shifted [] ρ i = refl
earlier-shifted (f ∷ fs) ρ i = earlier-shifted fs ρ i

-- A split grows the environment by the number of fields, so the slot numbers
-- assigned during elaboration are the ones the tree finds when it runs.
size-++ : ∀ (fs ρ : List A) → size (fs ++ ρ) ≡ size fs + size ρ
size-++ [] ρ = refl
size-++ (f ∷ fs) ρ rewrite size-++ fs ρ = refl

-- A constructor without fields leaves the environment as it was.
no-fields : ∀ (ρ : List A) → [] ++ ρ ≡ ρ
no-fields ρ = refl

-- Coverage, the order of splits, and the refinement of types are covered by
-- the executable cases; this proves only that slots are addressed correctly.
