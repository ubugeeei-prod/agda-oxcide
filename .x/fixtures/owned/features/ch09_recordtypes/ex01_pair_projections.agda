-- feature: recordtypes/example pair
-- expect: accept
-- note: adapted from the Agda user manual (record-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch09_recordtypes.ex01_pair_projections where

-- A record declaration defines a type constructor and one projection per
-- field. The record parameters are implicit arguments of the projections.

record Pair (A B : Set) : Set where
  field
    fst : A
    snd : B

first : {A B : Set} → Pair A B → A
first p = Pair.fst p

second : {A B : Set} → Pair A B → B
second p = Pair.snd p
