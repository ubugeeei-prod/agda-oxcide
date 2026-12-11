-- Pinned Agda 2.8.0 rejects this module with [SplitError.UnificationStuck].

{-# OPTIONS --without-K #-}

module nat_without_k where

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

unique : (n : Nat) (p : n ≡ n) → p ≡ refl
unique n refl = refl
