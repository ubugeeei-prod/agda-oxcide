-- feature: positivity_checking/no_positivity_check_pragma
-- expect: accept
-- NO_POSITIVITY_CHECK may also precede a record definition.
-- note: adapted from the Agda user manual (positivity-checking), MIT license
module ch27_positivity_checking.ex18_skip_single_rec where

{-# NO_POSITIVITY_CHECK #-}
record U : Set where
  field ap : U → U
