{-# OPTIONS --guardedness #-}
-- feature: copatterns/coinduction
-- expect: reject
-- agda-error: [TerminationIssue]
-- Projecting out of the corecursive call is not productive.
module ch24_copatterns.ex13_stream_unguarded where

open import Agda.Builtin.Nat

record Stream (A : Set) : Set where
  coinductive
  field
    head : A
    tail : Stream A

open Stream

stuck : Nat → Stream Nat
head (stuck n) = n
tail (stuck n) = tail (stuck n)
