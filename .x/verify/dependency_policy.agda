{-# OPTIONS --safe --without-K #-}

module dependency_policy where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)

-- Library layers

-- Generic libraries, the processor, and development tools. A library may
-- depend on its own layer and on the layers before it.
data Layer : Set where
  generic processor development : Layer

infix 4 _⊑_

_⊑_ : (dependency dependent : Layer) → Bool
generic ⊑ dependent = true
processor ⊑ generic = false
processor ⊑ processor = true
processor ⊑ development = true
development ⊑ generic = false
development ⊑ processor = false
development ⊑ development = true

⊑-refl : ∀ a → (a ⊑ a) ≡ true
⊑-refl generic = refl
⊑-refl processor = refl
⊑-refl development = refl

-- Only direct dependencies are inspected. That is enough: if every direct
-- dependency respects the layers, so does every indirect one.
⊑-trans : ∀ a b c → (a ⊑ b) ≡ true → (b ⊑ c) ≡ true → (a ⊑ c) ≡ true
⊑-trans generic b c p q = refl
⊑-trans processor processor c p q = q
⊑-trans processor development development p q = refl
⊑-trans development development c p q = q

-- So a generic library never reaches the processor, and nothing shipped
-- reaches development code, through any chain of dependencies.
generic-closed : ∀ a → (a ⊑ generic) ≡ true → a ≡ generic
generic-closed generic p = refl

shipped-closed : ∀ a → (a ⊑ processor) ≡ true → (development ⊑ a) ≡ false
shipped-closed generic p = refl
shipped-closed processor p = refl
