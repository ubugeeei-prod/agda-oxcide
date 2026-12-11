-- feature: module_system/module_application
-- expect: reject
-- agda-error: [AmbiguousModule]
module ch13_modulesystem.ex47_reject_two_applications_ambiguous where

-- Each application of a module copies it, so applying the same module
-- twice brings two different modules `N` into scope.

module A (X : Set₁) where
  module N where
    y : Set₁
    y = X

open A Set
open A Set
open N
