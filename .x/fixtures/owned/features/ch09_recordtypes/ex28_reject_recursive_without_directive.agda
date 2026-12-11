-- feature: recordtypes/recursive records
-- expect: reject
-- agda-error: Recursive record Tree needs to be declared as either inductive or
module ch09_recordtypes.ex28_reject_recursive_without_directive where

-- A recursive record must be declared `inductive` or `coinductive`.

open import Agda.Builtin.List

record Tree : Set where
  field
    subtrees : List Tree
