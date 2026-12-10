{-# OPTIONS --safe --without-K #-}

module lossless_dump where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)

-- A rendered atom stands for a byte emitted literally or as a quoted escape.
-- The native tests cover the concrete spellings and complete snapshot layout.

data Atom : Set where
  literal escaped : ℕ → Atom

encode : Bool → ℕ → Atom
encode false byte = literal byte
encode true byte = escaped byte

decode : Atom → ℕ
decode (literal byte) = byte
decode (escaped byte) = byte

encode-order : (ℕ → Bool) → List ℕ → List Atom
encode-order escape [] = []
encode-order escape (byte ∷ rest) =
  encode (escape byte) byte ∷ encode-order escape rest

decode-order : List Atom → List ℕ
decode-order [] = []
decode-order (atom ∷ rest) = decode atom ∷ decode-order rest

decode-encode : ∀ flag byte → decode (encode flag byte) ≡ byte
decode-encode false byte = refl
decode-encode true byte = refl

ordered-roundtrip : ∀ escape bytes →
  decode-order (encode-order escape bytes) ≡ bytes
ordered-roundtrip escape [] = refl
ordered-roundtrip escape (byte ∷ rest)
  rewrite decode-encode (escape byte) byte | ordered-roundtrip escape rest = refl

-- Each appended fragment consumes its byte count from the available budget.

remaining : ℕ → ℕ → Maybe ℕ
remaining budget zero = just budget
remaining zero (suc bytes) = nothing
remaining (suc budget) (suc bytes) = remaining budget bytes

accounts-for-output : ∀ budget bytes left →
  remaining budget bytes ≡ just left → bytes + left ≡ budget
accounts-for-output budget zero .budget refl = refl
accounts-for-output zero (suc bytes) left ()
accounts-for-output (suc budget) (suc bytes) left fits
  rewrite accounts-for-output budget bytes left fits = refl
