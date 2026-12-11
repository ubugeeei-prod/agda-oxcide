-- feature: coverage_checking/non_covering_pragma
-- expect: accept
-- NON_COVERING in front of the type signature turns the check off for one
-- definition.
-- note: adapted from the Agda user manual (coverage-checking), MIT license
module ch25_coverage_checking.ex05_non_covering_pragma where

open import Agda.Builtin.Bool

data Light : Set where
  red amber green : Light

{-# NON_COVERING #-}
go : Light → Bool
go red   = false
go green = true
