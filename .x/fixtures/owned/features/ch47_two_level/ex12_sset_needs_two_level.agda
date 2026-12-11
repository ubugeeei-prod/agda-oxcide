-- feature: two-level/option
-- expect: reject
-- agda-error: Universe SSet is disabled (use option --two-level to enable SSet)
module ch47_two_level.ex12_sset_needs_two_level where

-- The strict universes are available only with --two-level.

open import Agda.Primitive

data Unitˢ : SSet where
  ttˢ : Unitˢ
