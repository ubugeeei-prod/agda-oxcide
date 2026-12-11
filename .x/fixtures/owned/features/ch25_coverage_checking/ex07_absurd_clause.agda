-- feature: coverage_checking/absurd_pattern
-- expect: accept
-- A function out of an empty type has a single absurd clause with no
-- right-hand side.
module ch25_coverage_checking.ex07_absurd_clause where

data ⊥ : Set where

magic : {A : Set} → ⊥ → A
magic ()
