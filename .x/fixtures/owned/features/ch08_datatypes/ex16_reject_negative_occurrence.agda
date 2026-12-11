-- feature: datatypes/strict positivity
-- expect: reject
-- agda-error: Bad is not strictly positive, because it occurs
-- note: adapted from the Agda user manual (data-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch08_datatypes.ex16_reject_negative_occurrence where

-- `Bad` occurs to the left of an arrow in a constructor argument, which
-- is a negative position.

data Bad : Set where
  bad : (Bad → Bad) → Bad
