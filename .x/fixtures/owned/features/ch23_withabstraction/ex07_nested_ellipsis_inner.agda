-- feature: with_abstraction/nested
-- expect: reject
-- agda-error: [CoverageIssue]
-- `...` always belongs to the closest with-abstraction, regardless of
-- indentation: the last clause repeats the inner `true` case, and the
-- outer `true` case is missing.
module ch23_withabstraction.ex07_nested_ellipsis_inner where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

data Comparison : Set where
  equal greater less : Comparison

compare : Nat → Nat → Comparison
compare x y with x < y
... | false with y < x
...    | false = equal
...    | true  = greater
... | true = less
