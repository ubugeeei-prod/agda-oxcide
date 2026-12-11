-- feature: positivity_checking/no_positivity_check_pragma
-- expect: reject
-- agda-error: [NotStrictlyPositive]
-- The pragma covers only the definition (or block) it precedes; a later
-- independent negative type is still checked.
module ch27_positivity_checking.ex22_skip_only_marked where

{-# NO_POSITIVITY_CHECK #-}
data D : Set where
  lam : (D → D) → D

data E : Set where
  lam : (E → E) → E
