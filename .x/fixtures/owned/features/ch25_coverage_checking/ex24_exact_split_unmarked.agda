{-# OPTIONS --exact-split --warning=error #-}
-- feature: coverage_checking/exact_split
-- expect: reject
-- agda-error: CoverageNoExactSplit
-- Without the pragma, --exact-split reports the catchall clause, because
-- `same true false` does not reduce by it definitionally. The report is a
-- warning, made fatal here by --warning=error.
module ch25_coverage_checking.ex24_exact_split_unmarked where

open import Agda.Builtin.Bool

same : Bool → Bool → Bool
same true  true  = true
same false false = true
same _     _     = false
