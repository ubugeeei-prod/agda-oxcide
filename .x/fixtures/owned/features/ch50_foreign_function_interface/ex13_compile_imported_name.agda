-- feature: foreign-function-interface/compile-pragma
-- expect: accept
-- note: Agda reports the UselessPragma warning and ignores the pragma.
module ch50_foreign_function_interface.ex13_compile_imported_name where

-- A COMPILE pragma must sit in the module that defines its name. Elsewhere
-- it is ignored with a warning, and type checking still succeeds.

open import Agda.Builtin.Bool

{-# COMPILE GHC Bool = data Bool (True | False) #-}
