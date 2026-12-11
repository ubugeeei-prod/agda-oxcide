-- Pinned Agda 2.8.0 rejects this module with [BuiltinMustBeConstructor].

module true_axiom where

data B : Set where
  t f : B

postulate b : B

{-# BUILTIN BOOL B #-}
{-# BUILTIN TRUE b #-}
