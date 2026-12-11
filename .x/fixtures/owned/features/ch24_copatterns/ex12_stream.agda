{-# OPTIONS --guardedness #-}
-- feature: copatterns/coinduction
-- expect: accept
-- Copatterns define elements of coinductive records; a corecursive call
-- directly under a projection is guarded.
module ch24_copatterns.ex12_stream where

open import Agda.Builtin.Nat

record Stream (A : Set) : Set where
  coinductive
  field
    head : A
    tail : Stream A

open Stream

from : Nat → Stream Nat
head (from n) = n
tail (from n) = from (suc n)
