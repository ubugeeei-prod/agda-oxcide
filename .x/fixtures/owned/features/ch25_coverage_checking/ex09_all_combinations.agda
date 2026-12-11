-- feature: coverage_checking/multiple_arguments
-- expect: accept
-- Matching on several arguments needs a case for each combination of
-- constructors.
module ch25_coverage_checking.ex09_all_combinations where

open import Agda.Builtin.Bool

xor : Bool → Bool → Bool
xor false false = false
xor false true  = true
xor true  false = true
xor true  true  = false
