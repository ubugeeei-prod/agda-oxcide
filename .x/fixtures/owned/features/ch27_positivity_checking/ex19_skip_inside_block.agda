-- feature: positivity_checking/no_positivity_check_pragma
-- expect: accept
-- Inside an old-style `mutual` block, the pragma placed before any one
-- data/record definition switches the check off for the whole block.
-- note: adapted from the Agda user manual (positivity-checking), MIT license
module ch27_positivity_checking.ex19_skip_inside_block where

mutual
  data D : Set where
    lam : (D → D) → D

  {-# NO_POSITIVITY_CHECK #-}
  record U : Set where
    field ap : U → U
