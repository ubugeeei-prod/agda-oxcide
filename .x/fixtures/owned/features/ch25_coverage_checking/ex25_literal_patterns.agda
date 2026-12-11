-- feature: coverage_checking/literals
-- expect: reject
-- agda-error: [CoverageIssue]
-- Literal patterns on a built-in type with infinitely many values need a
-- catchall clause.
module ch25_coverage_checking.ex25_literal_patterns where

open import Agda.Builtin.Nat

small : Nat → Nat
small 0 = 1
small 1 = 2
small 2 = 3
