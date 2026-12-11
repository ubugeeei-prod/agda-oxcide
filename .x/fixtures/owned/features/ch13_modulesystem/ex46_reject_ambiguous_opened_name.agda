-- feature: module_system/name_modifiers
-- expect: reject
-- agda-error: [AmbiguousModule]
module ch13_modulesystem.ex46_reject_ambiguous_opened_name where

-- Opening two modules that each declare a module `N` puts both under the
-- name. A qualified name is looked up in both, but `N` itself cannot be
-- opened: it could be either module.

module A where
  module N where
    x : Set₁
    x = Set

module B where
  module N where
    y : Set₁
    y = Set

open A
open B

z : Set₁
z = N.x

open N
