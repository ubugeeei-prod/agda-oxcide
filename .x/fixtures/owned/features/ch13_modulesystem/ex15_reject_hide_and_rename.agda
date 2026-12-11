-- feature: module_system/name_modifiers
-- expect: reject
-- agda-error: Repeated name in import directive: x
module ch13_modulesystem.ex15_reject_hide_and_rename where

-- Hiding `x` and also renaming `x to z` is an error.

module A where
  postulate x y : Set

open A hiding (x) renaming (x to z)
