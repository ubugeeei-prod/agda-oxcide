{-# OPTIONS --no-termination-check #-}
-- feature: positivity_checking/no_positivity_check_pragma
-- expect: accept
-- note: NO_POSITIVITY_CHECK before a data definition switches the check off,
-- note: so even the classic false proof is accepted outside --safe.
-- note: adapted from the Agda user manual (positivity-checking), MIT license
module ch27_positivity_checking.ex17_skip_single_type where

data ⊥ : Set where

{-# NO_POSITIVITY_CHECK #-}
data D : Set where
  lam : (D → D) → D

{-# NO_POSITIVITY_CHECK #-}
data Bad : Set where
  bad : (Bad → ⊥) → Bad

unbad : Bad → ⊥
unbad (bad f) = f (bad f)
