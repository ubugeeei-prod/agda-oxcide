-- feature: foreign-function-interface/compile-as
-- expect: accept
-- note: adapted from the Agda user manual (foreign-function-interface), MIT license
module ch50_foreign_function_interface.ex08_export_as where

-- The `as` form exposes an Agda function to Haskell under a fixed name.

identity : {A : Set} → A → A
identity x = x

{-# COMPILE GHC identity as identityFromHs #-}
