-- feature: module_system/anonymous_modules
-- expect: reject
-- agda-error: _<ERROR>  N
module ch13_modulesystem.ex32_reject_applying_anonymous_modules where

-- An anonymous module has no name to refer to, so it cannot be applied.

module _ (A : Set) where
  postulate f : A

postulate N : Set

module X = _ N
