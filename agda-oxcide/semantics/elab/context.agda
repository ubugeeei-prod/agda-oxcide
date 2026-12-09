{-# OPTIONS --safe --without-K #-}

module context where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

private
  variable
    A : Set

-- A context is a list of slots. Matching on a variable does not rewrite the
-- terms that mention it: it gives the variable's slot a definition.

size : List A → ℕ
size [] = 0
size (_ ∷ xs) = suc (size xs)

infix 5 _⟨_⟩

_⟨_⟩ : List A → ℕ → Maybe A
[] ⟨ i ⟩ = nothing
(x ∷ xs) ⟨ zero ⟩ = just x
(x ∷ xs) ⟨ suc i ⟩ = xs ⟨ i ⟩

-- Give slot i the definition v.
_[_≔_] : List A → ℕ → A → List A
[] [ i ≔ v ] = []
(x ∷ xs) [ zero ≔ v ] = v ∷ xs
(x ∷ xs) [ suc i ≔ v ] = x ∷ xs [ i ≔ v ]

-- Refinement never adds or removes a slot, so the layout that case trees
-- rely on is unchanged.
size-≔ : ∀ (Γ : List A) i v → size (Γ [ i ≔ v ]) ≡ size Γ
size-≔ [] i v = refl
size-≔ (x ∷ Γ) zero v = refl
size-≔ (x ∷ Γ) (suc i) v rewrite size-≔ Γ i v = refl

-- The refined slot has its definition …
defined : ∀ (Γ : List A) i v x → Γ ⟨ i ⟩ ≡ just x → Γ [ i ≔ v ] ⟨ i ⟩ ≡ just v
defined (x ∷ Γ) zero v y p = refl
defined (x ∷ Γ) (suc i) v y p = defined Γ i v y p

data _≢ⁿ_ : ℕ → ℕ → Set where
  z≢s : ∀ {n} → zero ≢ⁿ suc n
  s≢z : ∀ {n} → suc n ≢ⁿ zero
  s≢s : ∀ {m n} → m ≢ⁿ n → suc m ≢ⁿ suc n

-- … and every other slot is untouched.
frame : ∀ (Γ : List A) i j v → i ≢ⁿ j → Γ [ i ≔ v ] ⟨ j ⟩ ≡ Γ ⟨ j ⟩
frame [] i j v i≢j = refl
frame (x ∷ Γ) zero (suc j) v z≢s = refl
frame (x ∷ Γ) (suc i) zero v s≢z = refl
frame (x ∷ Γ) (suc i) (suc j) v (s≢s i≢j) = frame Γ i j v i≢j

-- A second refinement of the same slot replaces the first.
≔-idem : ∀ (Γ : List A) i v w → Γ [ i ≔ v ] [ i ≔ w ] ≡ Γ [ i ≔ w ]
≔-idem [] i v w = refl
≔-idem (x ∷ Γ) zero v w = refl
≔-idem (x ∷ Γ) (suc i) v w rewrite ≔-idem Γ i v w = refl

-- Refining a slot outside the context changes nothing.
≔-beyond : ∀ (Γ : List A) v → Γ [ size Γ ≔ v ] ≡ Γ
≔-beyond [] v = refl
≔-beyond (x ∷ Γ) v rewrite ≔-beyond Γ v = refl

-- Re-evaluation of the values that mention a refined slot is not modeled;
-- the executable cases check it against the kernel.
