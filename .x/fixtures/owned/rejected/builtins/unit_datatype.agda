-- Pinned Agda 2.8.0 rejects this module with [InvalidBuiltin].

module unit_datatype where

data T : Set where
  tt : T

{-# BUILTIN UNIT T #-}
