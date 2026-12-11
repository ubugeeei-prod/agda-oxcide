-- feature: recordtypes/decomposing record values
-- expect: accept
-- note: adapted from the Agda user manual (record-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch09_recordtypes.ex18_matching_on_records where

-- Inductive records can be matched by constructor, by a let binding, or
-- by a record expression used as a pattern.

open import Agda.Builtin.Nat

record Pair (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B

sum-match : Pair Nat Nat → Nat
sum-match (x , y) = x + y

sum-let : Pair Nat Nat → Nat
sum-let p = let (x , y) = p in x + y

sum-record-match : Pair Nat Nat → Nat
sum-record-match record { fst = x ; snd = y } = x + y
