-- feature: module_system/name_modifiers
-- expect: reject
-- agda-error: Repeated name in import directive: x
module ch13_modulesystem.ex14_reject_hide_and_select where

-- Hiding `x` and also listing it in `using` is an error.

module A where
  postulate x : Set

open A hiding (x) using (x)
