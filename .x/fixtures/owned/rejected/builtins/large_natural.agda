-- Pinned Agda 2.8.0 rejects this module with [UnequalSorts].

module large_natural where

data N : Set₁ where
  z : N
  s : N → N

{-# BUILTIN NATURAL N #-}
