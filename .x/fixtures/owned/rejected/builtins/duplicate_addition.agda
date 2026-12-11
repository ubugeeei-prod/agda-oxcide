-- Pinned Agda 2.8.0 rejects this module with [DuplicatePrimitiveBinding].

module duplicate_addition where

open import Agda.Builtin.Nat

plus : Nat → Nat → Nat
plus zero n = n
plus (suc m) n = suc (plus m n)

{-# BUILTIN NATPLUS plus #-}
