-- feature: datatypes/indexed datatypes
-- expect: reject
-- agda-error: does not fit into data type of sort Set.
module ch08_datatypes.ex13_reject_argument_too_large where

-- The constructor arguments must fit in the datatype's sort: a `Set`
-- argument needs a datatype in `Set₁`.

data Box : Set where
  box : Set → Box
