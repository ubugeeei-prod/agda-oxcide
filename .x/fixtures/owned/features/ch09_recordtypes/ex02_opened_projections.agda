-- feature: recordtypes/example pair
-- expect: accept
-- note: adapted from the Agda user manual (record-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch09_recordtypes.ex02_opened_projections where

-- Opening the record module brings the projections into scope without
-- the `Pair.` prefix.

record Pair (A B : Set) : Set where
  field
    fst : A
    snd : B

open Pair

first : {A B : Set} → Pair A B → A
first p = fst p
