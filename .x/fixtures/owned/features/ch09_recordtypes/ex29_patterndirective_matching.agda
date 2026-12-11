-- feature: recordtypes/inductive records
-- expect: accept
-- note: adapted from the Agda user manual (record-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch09_recordtypes.ex29_patterndirective_matching where

-- An inductive record without η-equality can still be matched on if it
-- carries the `pattern` directive.

open import Agda.Builtin.List

record HereditaryList : Set where
  inductive
  no-eta-equality
  pattern
  field sublists : List HereditaryList

pred : HereditaryList → List HereditaryList
pred record { sublists = ts } = ts
