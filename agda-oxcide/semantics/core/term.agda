{-# OPTIONS --safe --without-K #-}

module term where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

private
  variable
    A : Set

-- Globals and metavariables live in append-only stores. An identifier is the
-- position at which its entry was added.

infixl 5 _▷_

-- Add an entry at the end.
_▷_ : List A → A → List A
[] ▷ x = x ∷ []
(y ∷ ys) ▷ x = y ∷ (ys ▷ x)

size : List A → ℕ
size [] = 0
size (_ ∷ xs) = suc (size xs)

infix 5 _⟨_⟩

_⟨_⟩ : List A → ℕ → Maybe A
[] ⟨ i ⟩ = nothing
(x ∷ xs) ⟨ zero ⟩ = just x
(x ∷ xs) ⟨ suc i ⟩ = xs ⟨ i ⟩

-- Adding an entry grows the store by one, so identifiers are dense.
size-▷ : ∀ (s : List A) x → size (s ▷ x) ≡ suc (size s)
size-▷ [] x = refl
size-▷ (y ∷ ys) x rewrite size-▷ ys x = refl

-- The new entry is found at the identifier the store returned for it.
fresh : ∀ (s : List A) x → (s ▷ x) ⟨ size s ⟩ ≡ just x
fresh [] x = refl
fresh (y ∷ ys) x = fresh ys x

-- Entries never move: an identifier that was valid keeps its entry.
stable : ∀ (s : List A) x i v → s ⟨ i ⟩ ≡ just v → (s ▷ x) ⟨ i ⟩ ≡ just v
stable (y ∷ ys) x zero v p = p
stable (y ∷ ys) x (suc i) v p = stable ys x i v p

-- Nothing is stored at or beyond the size: there are no dangling identifiers.
beyond : ∀ (s : List A) → s ⟨ size s ⟩ ≡ nothing
beyond [] = refl
beyond (y ∷ ys) = beyond ys

-- The native stores are growable arrays with a capacity limit; resizing and
-- the limit are covered by the executable cases.
