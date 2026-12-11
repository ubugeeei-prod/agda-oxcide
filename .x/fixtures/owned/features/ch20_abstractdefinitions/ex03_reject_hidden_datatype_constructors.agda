-- feature: abstract_definitions/synopsis
-- expect: reject
-- agda-error: Constructor c is abstract, thus, not in scope here
module ch20_abstractdefinitions.ex03_reject_hidden_datatype_constructors where

-- An abstract data type does not expose its constructors outside the
-- block.

abstract
  data D : Set where
    c : D

value : D
value = c
