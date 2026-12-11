-- Pinned Agda 2.8.0 rejects this module with [CoverageIssue].

module copattern_missing where

open import Agda.Builtin.Nat

record Pair : Set where
  field
    first second : Nat

open Pair

half : Pair
first half = 0
