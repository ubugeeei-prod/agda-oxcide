-- feature: datatypes/simple datatypes
-- expect: reject
-- agda-error: Duplicate constructor same in datatype
module ch08_datatypes.ex07_reject_duplicate_constructors where

-- Constructor names must be new with respect to the current signature.

data Twice : Set where
  same : Twice
  same : Twice
