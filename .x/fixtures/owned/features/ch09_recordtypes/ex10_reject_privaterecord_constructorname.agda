-- feature: recordtypes/records with anonymous constructors
-- expect: reject
-- agda-error: Not in scope:
module ch09_recordtypes.ex10_reject_privaterecord_constructorname where

-- `R.constructor` is only available where the record itself is in scope.

module Hidden where
  private
    record R : Set where

r = Hidden.R.constructor
