-- feature: foreign-function-interface/compile-pragma
-- expect: accept
-- note: Agda reports the NotInScope warning and ignores the pragma.
module ch50_foreign_function_interface.ex14_compile_unknown_name where

-- The name in a COMPILE pragma must be in scope. An unknown name is
-- reported as a warning, not an error.

{-# COMPILE GHC missing = undefined #-}
