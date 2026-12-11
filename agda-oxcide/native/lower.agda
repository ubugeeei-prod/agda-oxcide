{-# OPTIONS --safe --without-K #-}

module lower where

open import Agda.Builtin.Bool using (Bool)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Nat using (Nat)

data Type : Set where
  boolean natural other : Type

data Value : Set where
  bool : Bool → Value
  nat : Nat → Value

data Program : Set where
  lowered-bool : Bool → Program
  lowered-nat : Nat → Program

select : Type → Bool → Nat → Maybe Program
select boolean b n = just (lowered-bool b)
select natural b n = just (lowered-nat n)
select other b n = nothing

execute : Program → Value
execute (lowered-bool b) = bool b
execute (lowered-nat n) = nat n

unsupported : (b : Bool) (n : Nat) → select other b n ≡ nothing
unsupported b n = refl

boolean-result : (b : Bool) → execute (lowered-bool b) ≡ bool b
boolean-result b = refl

natural-result : (n : Nat) → execute (lowered-nat n) ≡ nat n
natural-result n = refl
