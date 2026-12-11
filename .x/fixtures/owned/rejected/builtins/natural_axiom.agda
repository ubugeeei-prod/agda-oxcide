-- Pinned Agda 2.8.0 rejects this module with [BuiltinMustBeData].

module natural_axiom where

postulate N : Set

{-# BUILTIN NATURAL N #-}
