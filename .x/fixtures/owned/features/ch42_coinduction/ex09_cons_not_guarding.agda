{-# OPTIONS --guardedness #-}
-- feature: coinduction/coinductive-constructors
-- expect: reject
-- agda-error: Termination checking failed for the following functions:
module ch42_coinduction.ex09_cons_not_guarding where

-- A call under a coinductive record constructor is not guarded. Only
-- copattern matching makes corecursion productive.

open import ch42_coinduction.ex07_named_cons_on_rhs

cycle : {A : Set} → A → Stream A
cycle a = cons a (cycle a)
