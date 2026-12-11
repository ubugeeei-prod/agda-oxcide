-- feature: function_definitions/exact split and CATCHALL
-- expect: accept
-- note: Agda 2.8.0 reports a UselessPragma warning but accepts the module.
module ch07_function_definitions.ex23_useless_catchall_warning where

-- A CATCHALL pragma on a clause that holds definitionally anyway is
-- superfluous and only produces a warning.

open import Agda.Builtin.Bool

not : Bool → Bool
not true  = false
{-# CATCHALL #-}
not false = true
