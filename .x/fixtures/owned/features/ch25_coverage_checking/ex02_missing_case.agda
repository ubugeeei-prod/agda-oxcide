-- feature: coverage_checking/single_match
-- expect: reject
-- agda-error: [CoverageIssue]
-- Leaving out the clause for `amber` makes the definition incomplete.
module ch25_coverage_checking.ex02_missing_case where

open import Agda.Builtin.Bool

data Light : Set where
  red amber green : Light

go : Light → Bool
go red   = false
go green = true
