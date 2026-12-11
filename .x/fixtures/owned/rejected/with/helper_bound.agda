-- Pinned Agda 2.8.0 rejects this module with [WithOnFreeVariable].

{-# OPTIONS --safe --without-K #-}

module helper_bound where

-- The where block's module binds the clause's variables, so a
-- with-expression may not reduce to one of them.

open import Agda.Builtin.Nat

f : Nat → Nat
f n with it
  where
  it : Nat
  it = n
... | zero = zero
... | suc m = m
