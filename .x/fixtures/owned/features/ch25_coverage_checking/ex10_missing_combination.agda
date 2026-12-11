-- feature: coverage_checking/multiple_arguments
-- expect: reject
-- agda-error: [CoverageIssue]
-- Each argument is covered on its own, but the combination `true false`
-- is missing.
module ch25_coverage_checking.ex10_missing_combination where

open import Agda.Builtin.Bool

xor : Bool → Bool → Bool
xor false false = false
xor false true  = true
xor true  true  = false
