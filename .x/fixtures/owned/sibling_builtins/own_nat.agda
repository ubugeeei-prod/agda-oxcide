module sibling_builtins.own_nat where

-- Binds NATURAL itself, with the successor first.
data N : Set where
  suc : N → N
  zero : N

{-# BUILTIN NATURAL N #-}
