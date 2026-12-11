-- feature: recordtypes/records with anonymous constructors
-- expect: reject
-- agda-error: is abstract, thus, not in scope here
module ch09_recordtypes.ex09_reject_abstractrecord_constructorname where

-- The constructor of an abstract record cannot be used outside the
-- abstract block.

abstract
  record S : Set where

s : S
s = S.constructor
