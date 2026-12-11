{-# OPTIONS --without-K --exact-split #-}
-- feature: core_language/declarations
-- expect: accept
module ch02_core_language.ex06_program_options where

-- An OPTIONS pragma at the top of a file sets program options for it.

open import Agda.Builtin.Bool

not : Bool → Bool
not true  = false
not false = true
