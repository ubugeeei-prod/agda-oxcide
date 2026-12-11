{-# OPTIONS -Werror #-}
-- feature: opaque_definitions/overview
-- expect: reject
-- agda-error: Only function definitions can be marked opaque.
module ch21_opaquedefinitions.ex13_reject_sealed_datatype where

-- Only function definitions can be opaque; a block holding just a data
-- type warns that the data type stays transparent.

opaque
  data D : Set where
    c : D
