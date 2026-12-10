{-# OPTIONS --safe --without-K #-}

module int_option where

open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Maybe using (Maybe; nothing; just)
open import Agda.Builtin.Equality using (_≡_; refl)

-- Model nonnegative identities below a reserved maximum.
data Index : Nat → Set where
  first : ∀ {n} → Index (suc n)
  next : ∀ {n} → Index n → Index (suc n)

ordinal : ∀ {n} → Index n → Nat
ordinal first = 0
ordinal (next value) = suc (ordinal value)

encode : ∀ {n} → Maybe (Index n) → Nat
encode {n} nothing = n
encode (just value) = ordinal value

advance : ∀ {n} → Maybe (Index n) → Maybe (Index (suc n))
advance nothing = nothing
advance (just value) = just (next value)

decode : (n : Nat) → Nat → Maybe (Index n)
decode zero value = nothing
decode (suc n) zero = just first
decode (suc n) (suc value) = advance (decode n value)

decode-empty : (n : Nat) → decode n n ≡ nothing
decode-empty zero = refl
decode-empty (suc n) rewrite decode-empty n = refl

decode-present : ∀ {n} (value : Index n) → decode n (ordinal value) ≡ just value
decode-present first = refl
decode-present (next value) rewrite decode-present value = refl

round-trip : ∀ {n} (entry : Maybe (Index n)) → decode n (encode entry) ≡ entry
round-trip {n} nothing = decode-empty n
round-trip (just value) = decode-present value
