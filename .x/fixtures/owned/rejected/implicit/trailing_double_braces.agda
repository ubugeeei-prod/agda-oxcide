-- Pinned Agda 2.8.0 rejects this module with [UnequalTerms].

{-# OPTIONS --safe --without-K #-}

module trailing_double_braces where

-- An instance binder after the last pattern is bound by the clause too.

open import Agda.Builtin.Nat using (Nat)

f : {{n : Nat}} → Nat
f = λ {{n}} → n
