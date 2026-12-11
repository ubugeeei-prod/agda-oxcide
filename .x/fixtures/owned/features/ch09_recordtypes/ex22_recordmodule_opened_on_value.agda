-- feature: recordtypes/record modules
-- expect: accept
-- note: adapted from the Agda user manual (record-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch09_recordtypes.ex22_recordmodule_opened_on_value where

-- The record module is parameterised by a record value; opening it on `p`
-- binds `fst` and `snd` to the fields of `p`.

record Pair (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B

swap : {A B : Set} → Pair A B → Pair B A
swap p = snd , fst
  where open Pair p
