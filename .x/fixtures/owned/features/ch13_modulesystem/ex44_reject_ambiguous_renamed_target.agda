-- feature: module_system/import_directives
-- expect: reject
-- agda-error: [AmbiguousModule]
module ch13_modulesystem.ex44_reject_ambiguous_renamed_target where

-- Renaming `K` to `N` while `N` is kept leaves two modules named `N`.
-- Agda only warns about the clash, but opening `N` is ambiguous.

module A where
  module N where
    postulate X : Set
  module K where
    postulate Y : Set

open A renaming (module K to N)

open N
