-- Pinned Agda 2.8.0 rejects this module with [DuplicateBuiltinBinding].

module swapped_booleans where

-- Agda.Builtin.Nat imports Agda.Builtin.Bool, which already binds BOOL.
open import Agda.Builtin.Nat

data B : Set where
  yes no : B

{-# BUILTIN BOOL B #-}
{-# BUILTIN TRUE no #-}
{-# BUILTIN FALSE yes #-}
