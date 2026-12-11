-- feature: coverage_checking/single_match
-- expect: reject
-- agda-error: [CoverageIssue]
-- note: A false proof by omission: skipping the `zero` case would turn
-- note: `nat-empty` into a proof that Nat is empty, and `absurd` into ⊥.
module ch25_coverage_checking.ex03_missing_case_false_proof where

open import Agda.Builtin.Nat

data ⊥ : Set where

nat-empty : Nat → ⊥
nat-empty (suc n) = nat-empty n

absurd : ⊥
absurd = nat-empty zero
