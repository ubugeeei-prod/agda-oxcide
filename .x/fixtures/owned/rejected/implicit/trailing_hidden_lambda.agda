-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

{-# OPTIONS --safe --without-K #-}

module trailing_hidden_lambda where

-- The clause of [f] already binds the hidden argument, so its body has the
-- type Nat and cannot be a hidden lambda. Pinned Agda 2.8.0 rejects this.

open import Agda.Builtin.Nat using (Nat)

f : {y : Nat} → Nat
f = λ {y} → y
