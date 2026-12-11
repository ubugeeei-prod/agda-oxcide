-- feature: module_system/module_application
-- expect: reject
-- agda-error: The arguments to M do not fit the telescope (A : Set)
module ch13_modulesystem.ex30_reject_application_arity where

-- A module application must fit the module's parameter telescope; `M`
-- takes one argument, not two.

module M (A : Set) where
  postulate f : A

postulate N : Set

module X = M N N
