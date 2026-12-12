{-# OPTIONS --safe --without-K #-}

module lower_entry where

open import Agda.Builtin.Nat using (Nat; zero)
open import Agda.Builtin.Equality using (_≡_; refl)

record Entry : Set where
  constructor entry
  field arity resultBits : Nat

closed-entry : Entry
closed-entry = entry zero 64

zero-argument : Entry.arity closed-entry ≡ zero
zero-argument = refl

returns-word : Entry.resultBits closed-entry ≡ 64
returns-word = refl
