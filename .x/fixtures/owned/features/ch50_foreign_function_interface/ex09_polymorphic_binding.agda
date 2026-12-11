-- feature: foreign-function-interface/polymorphism
-- expect: accept
-- note: adapted from the Agda user manual (foreign-function-interface), MIT license
module ch50_foreign_function_interface.ex09_polymorphic_binding where

-- Type arguments survive compilation, so the Haskell code for a
-- polymorphic postulate discards them explicitly.

open import Agda.Builtin.IO

postulate
  ioReturn : {A : Set} → A → IO A

{-# COMPILE GHC ioReturn = \ _ x -> return x #-}
