-- Pinned Agda 2.8.0 rejects this module with [DuplicateBuiltinBinding].

module duplicate_natural where

-- Agda.Builtin.Nat already binds NATURAL in this module's scope.
open import Agda.Builtin.Nat

data N : Set where
  z : N
  s : N → N

{-# BUILTIN NATURAL N #-}
