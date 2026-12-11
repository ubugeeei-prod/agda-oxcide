-- feature: positivity_checking/no_positivity_check_pragma
-- expect: accept
-- The pragma may also precede the `mutual` keyword itself.
-- note: adapted from the Agda user manual (positivity-checking), MIT license
module ch27_positivity_checking.ex20_skip_before_block where

{-# NO_POSITIVITY_CHECK #-}
mutual
  data D : Set where
    lam : (D → D) → D

  record U : Set where
    field ap : U → U
