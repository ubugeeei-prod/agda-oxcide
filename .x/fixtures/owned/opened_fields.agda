{-# OPTIONS --safe --without-K #-}

module opened_fields where

-- Opening a record module with {{...}} takes the record value as an
-- instance argument of each field. Pinned Agda 2.8.0 accepts this module.

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)

record Eq (A : Set) : Set where
  field
    _==_ : A → A → Bool
    reflexive : (x : A) → (x == x) ≡ true

open Eq {{...}} public

same : Bool → Bool → Bool
same true true = true
same false false = true
same _ _ = false

instance
  eqBool : Eq Bool
  eqBool = record { _==_ = same ; reflexive = λ { true → refl ; false → refl } }

check : (true == false) ≡ false
check = refl

proof : (false == false) ≡ true
proof = reflexive false

explicit : Bool
explicit = _==_ {{eqBool}} true true
