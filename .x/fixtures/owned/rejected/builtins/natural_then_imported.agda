-- Pinned Agda 2.8.0 rejects this module with [DuplicateBuiltinBinding].

module natural_then_imported where

-- An import binds NATURAL too, wherever it stands in the module.
data N : Set where
  z : N
  s : N → N

{-# BUILTIN NATURAL N #-}

open import Agda.Builtin.Nat
