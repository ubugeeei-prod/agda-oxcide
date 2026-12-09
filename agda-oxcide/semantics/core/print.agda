{-# OPTIONS --safe --without-K #-}

module print where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A universe level is displayed as a subscript (Set₂) when it is a closed
-- numeral, and as an applied level (Set ℓ) otherwise.
infixl 6 _⊔′_

data Level : Set where
  lzero : Level
  lsuc : Level → Level
  var : ℕ → Level
  _⊔′_ : Level → Level → Level

map : (ℕ → ℕ) → Maybe ℕ → Maybe ℕ
map f nothing = nothing
map f (just x) = just (f x)

-- The numeral a level denotes, when it is one.
closed : Level → Maybe ℕ
closed lzero = just 0
closed (lsuc ℓ) = map suc (closed ℓ)
closed (var x) = nothing
closed (ℓ ⊔′ ℓ′) = nothing

numeral : ℕ → Level
numeral zero = lzero
numeral (suc n) = lsuc (numeral n)

-- Every numeral is displayed as itself.
closed-numeral : ∀ n → closed (numeral n) ≡ just n
closed-numeral zero = refl
closed-numeral (suc n) rewrite closed-numeral n = refl

-- A level over a variable is never displayed as a numeral, however many
-- successors surround it.
open-above : (n x : ℕ) → Level
open-above zero x = var x
open-above (suc n) x = lsuc (open-above n x)

closed-open : ∀ n x → closed (open-above n x) ≡ nothing
closed-open zero x = refl
closed-open (suc n) x rewrite closed-open n x = refl

-- Set₀ is written Set, and Set₁ is its type.
_ : closed (numeral 0) ≡ just 0
_ = refl

_ : closed (lsuc (lsuc lzero)) ≡ just 2
_ = refl

-- Names, mixfix display, and parenthesization are covered by the executable
-- cases; the kernel normalizes maxima before display, so ⊔′ is never closed.
