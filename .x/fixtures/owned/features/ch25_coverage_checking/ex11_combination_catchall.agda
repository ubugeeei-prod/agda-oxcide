-- feature: coverage_checking/multiple_arguments
-- expect: accept
-- A final catchall over both arguments replaces the remaining combinations.
module ch25_coverage_checking.ex11_combination_catchall where

open import Agda.Builtin.Bool

same : Bool → Bool → Bool
same true  true  = true
same false false = true
same _     _     = false
