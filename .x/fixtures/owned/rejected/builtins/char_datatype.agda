-- Pinned Agda 2.8.0 rejects this module with [BuiltinMustBePostulate].

module char_datatype where

data C : Set where
  c : C

{-# BUILTIN CHAR C #-}
