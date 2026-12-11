{-# OPTIONS --safe #-}
-- feature: positivity_checking/no_positivity_check_pragma
-- expect: reject
-- agda-error: Cannot use NO_POSITIVITY_CHECK pragma with safe flag.
-- The pragma is forbidden under --safe, so it cannot smuggle in ⊥.
module ch27_positivity_checking.ex23_skip_under_safe where

data ⊥ : Set where

{-# NO_POSITIVITY_CHECK #-}
data Bad : Set where
  bad : (Bad → ⊥) → Bad
