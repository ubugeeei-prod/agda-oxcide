{-# OPTIONS -Werror #-}
-- feature: module_system/name_modifiers
-- expect: reject
-- agda-error: The module A doesn't export the following:
module ch13_modulesystem.ex18_reject_bare_submodule_name where

-- Mentioning a pure module `M` without the `module` keyword is ignored with
-- a warning; `-Werror` turns that warning into a failure.

module A where
  module M where
    postulate y : Set

open A using (M)
