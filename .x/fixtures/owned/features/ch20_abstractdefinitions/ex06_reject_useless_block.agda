{-# OPTIONS -Werror #-}
-- feature: abstract_definitions/synopsis
-- expect: reject
-- agda-error: Using abstract here has no effect. Abstract applies to only
module ch20_abstractdefinitions.ex06_reject_useless_block where

-- Other declarations, such as postulates, cannot be abstract; the keyword
-- is ignored with a warning, fatal under `-Werror`.

abstract
  postulate A : Set
