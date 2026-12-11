-- Pinned Agda 2.8.0 rejects this module with [NotInScope].

{-# OPTIONS --safe --without-K #-}

module helper_scope where

-- A where block on a with clause is not in scope in the with-clauses below.

open import Agda.Builtin.Nat

f : Nat → Nat
f n with g n
  where
  g : Nat → Nat
  g m = suc m
... | zero = g 0
... | suc m = m
