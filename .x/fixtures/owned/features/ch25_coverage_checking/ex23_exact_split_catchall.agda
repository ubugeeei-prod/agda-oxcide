{-# OPTIONS --exact-split #-}
-- feature: coverage_checking/exact_split
-- expect: accept
-- With --exact-split, a catchall clause that does not hold definitionally
-- must be marked with the CATCHALL pragma.
module ch25_coverage_checking.ex23_exact_split_catchall where

open import Agda.Builtin.Bool

same : Bool → Bool → Bool
same true  true  = true
same false false = true
{-# CATCHALL #-}
same _     _     = false
