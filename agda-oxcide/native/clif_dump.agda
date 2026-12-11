{-# OPTIONS --safe --without-K #-}

module clif_dump where

open import Agda.Builtin.Bool using (Bool; false; true)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Nat using (Nat; zero; suc)

data Type : Set where
  boolean natural other : Type

data Writer : Set where
  refused limited broken : Writer
  complete : Nat → Writer

select : Type → Writer → Writer → Writer
select boolean bool nat = bool
select natural bool nat = nat
select other bool nat = refused

within : Nat → Nat → Bool
within zero bound = true
within (suc bytes) zero = false
within (suc bytes) (suc bound) = within bytes bound

bounded : Nat → Writer → Writer
bounded bound refused = refused
bounded bound limited = limited
bounded bound broken = broken
bounded bound (complete bytes) with within bytes bound
... | true = complete bytes
... | false = limited

unsupported : (bound : Nat) (bool nat : Writer) →
  bounded bound (select other bool nat) ≡ refused
unsupported bound bool nat = refl

within-self : (bytes : Nat) → within bytes bytes ≡ true
within-self zero = refl
within-self (suc bytes) = within-self bytes

within-next : (bound : Nat) → within (suc bound) bound ≡ false
within-next zero = refl
within-next (suc bound) = within-next bound

exact-output : (bytes : Nat) → bounded bytes (complete bytes) ≡ complete bytes
exact-output bytes rewrite within-self bytes = refl

oversized-output : (bound : Nat) → bounded bound (complete (suc bound)) ≡ limited
oversized-output bound rewrite within-next bound = refl
