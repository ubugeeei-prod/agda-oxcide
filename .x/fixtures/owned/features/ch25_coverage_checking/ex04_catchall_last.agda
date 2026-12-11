-- feature: coverage_checking/catchall
-- expect: accept
-- A variable or wildcard pattern in the last clause covers the remaining
-- constructors.
module ch25_coverage_checking.ex04_catchall_last where

open import Agda.Builtin.Bool

data Light : Set where
  red amber green : Light

go : Light → Bool
go green = true
go _     = false

stop : Light → Bool
stop red   = true
stop other = false
