{-# OPTIONS --guardedness #-}
-- feature: recordtypes/coinductive records
-- expect: accept
-- note: adapted from the Agda user manual (record-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch09_recordtypes.ex33_infinite_stream where

-- A `coinductive` record allows infinitely deep values, defined by
-- copatterns.

open import Agda.Builtin.Nat

record Stream (A : Set) : Set where
  coinductive
  constructor _::_
  field
    head : A
    tail : Stream A
open Stream

natsFrom : Nat → Stream Nat
head (natsFrom n) = n
tail (natsFrom n) = natsFrom (suc n)
