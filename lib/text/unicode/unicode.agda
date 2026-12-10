{-# OPTIONS --safe --without-K #-}

module unicode where

open import Agda.Builtin.Nat using () renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; false; true)
open import Agda.Builtin.Char using (primIsSpace; primIsAlpha; primIsPrint; primToLower)
open import Agda.Builtin.Equality using (_≡_; refl)

-- Shape of a checked lookup. The range test in the implementation provides
-- this view before an index can reach the packed tables.
data Range : Set where
  inside outside : ℕ → Range

property : (ℕ → Bool) → Range → Bool
property table (inside code) = table code
property table (outside _) = false

mapped : (ℕ → ℕ) → Range → ℕ
mapped table (inside code) = table code
mapped table (outside code) = code

outside-has-no-property : ∀ table code → property table (outside code) ≡ false
outside-has-no-property table code = refl

outside-maps-to-itself : ∀ table code → mapped table (outside code) ≡ code
outside-maps-to-itself table code = refl

nonbreaking-space : primIsSpace '\xa0' ≡ true
nonbreaking-space = refl

unicode-line-separator : primIsSpace '\x2028' ≡ false
unicode-line-separator = refl

letter-and-printable : primIsAlpha '猫' ≡ primIsPrint '猫'
letter-and-printable = refl

greek-simple-case : primToLower 'Σ' ≡ 'σ'
greek-simple-case = refl
