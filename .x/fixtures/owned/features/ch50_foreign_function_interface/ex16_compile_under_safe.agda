{-# OPTIONS --safe #-}
-- feature: foreign-function-interface/safe
-- expect: reject
-- agda-error: COMPILE pragma not allowed in safe mode.
module ch50_foreign_function_interface.ex16_compile_under_safe where

-- A COMPILE pragma can make compiled code disagree with the checked
-- definitions, so --safe forbids it.

data Bit : Set where
  zero one : Bit

{-# COMPILE GHC Bit = data Bool (False | True) #-}
