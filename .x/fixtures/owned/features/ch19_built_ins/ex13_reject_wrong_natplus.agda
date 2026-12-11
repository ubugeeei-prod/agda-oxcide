-- feature: built_ins/natural_numbers/functions
-- expect: reject
-- agda-error: when checking the pragma BUILTIN NATPLUS _+_
module ch19_built_ins.ex13_reject_wrong_natplus where

-- Agda checks that a definition bound to `NATPLUS` really is addition;
-- this one forgets a `suc`.

data Nat : Set where
  zero : Nat
  suc  : Nat → Nat
{-# BUILTIN NATURAL Nat #-}

_+_ : Nat → Nat → Nat
zero  + m = m
suc n + m = n + m
{-# BUILTIN NATPLUS _+_ #-}
