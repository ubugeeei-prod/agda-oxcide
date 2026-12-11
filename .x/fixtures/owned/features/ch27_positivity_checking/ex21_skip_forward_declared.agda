-- feature: positivity_checking/no_positivity_check_pragma
-- expect: accept
-- In a block of forward declarations, the pragma may precede any one
-- declaration or definition of a data/record type in the block.
-- note: adapted from the Agda user manual (positivity-checking), MIT license
module ch27_positivity_checking.ex21_skip_forward_declared where

record U : Set
data D   : Set

record U where
  field ap : U → U

{-# NO_POSITIVITY_CHECK #-}
data D where
  lam : (D → D) → D
