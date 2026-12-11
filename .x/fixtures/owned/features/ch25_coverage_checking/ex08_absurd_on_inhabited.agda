-- feature: coverage_checking/absurd_pattern
-- expect: reject
-- agda-error: [ShouldBeEmpty]
-- An absurd pattern is only allowed when the type is evidently empty;
-- `Unit` has a constructor, so `()` cannot prove ⊥ from it.
module ch25_coverage_checking.ex08_absurd_on_inhabited where

data ⊥ : Set where

data Unit : Set where
  unit : Unit

bad : Unit → ⊥
bad ()
