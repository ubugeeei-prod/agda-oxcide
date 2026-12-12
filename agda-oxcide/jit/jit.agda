{-# OPTIONS --safe --without-K #-}

module jit where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.Equality using (_≡_; refl)

-- Semantics of the closed residual program. Host instruction encodings and
-- executable memory lifetime are checked at the native implementation boundary.
data Scalar : Set where
  boolean : Bool → Scalar
  natural : Nat → Scalar

encode : Scalar → Nat
encode (boolean false) = zero
encode (boolean true) = suc zero
encode (natural n) = n

select : Bool → Scalar → Scalar → Scalar
select false yes no = no
select true yes no = yes

select-word : Bool → Nat → Nat → Nat
select-word false yes no = no
select-word true yes no = yes

selection-preserves-result : (b : Bool) (yes no : Scalar) →
  encode (select b yes no) ≡ select-word b (encode yes) (encode no)
selection-preserves-result false yes no = refl
selection-preserves-result true yes no = refl
