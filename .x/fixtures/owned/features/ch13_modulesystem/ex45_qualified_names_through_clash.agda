-- feature: module_system/import_directives
-- expect: accept
module ch13_modulesystem.ex45_qualified_names_through_clash where

-- Two modules named `N` after a clashing renaming: a qualified name is
-- looked up in both of them.

module A where
  module N where
    postulate X : Set
  module K where
    postulate Y : Set

open A renaming (module K to N)

Z : Set
Z = N.X

W : Set
W = N.Y
