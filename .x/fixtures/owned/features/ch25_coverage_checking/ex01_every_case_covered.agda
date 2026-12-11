-- feature: coverage_checking/single_match
-- expect: accept
-- Matching on one argument of a simple data type needs a clause for each
-- constructor.
module ch25_coverage_checking.ex01_every_case_covered where

open import Agda.Builtin.Bool

data Light : Set where
  red amber green : Light

go : Light → Bool
go red   = false
go amber = false
go green = true
