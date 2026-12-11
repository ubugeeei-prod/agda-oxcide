{-# OPTIONS --safe #-}
-- feature: safe_agda/compile_pragma
-- expect: reject
-- agda-error: COMPILE pragma not allowed in safe mode.
-- COMPILE pragmas can change the meaning of code during compilation.
module ch33_safe_agda.ex25_compile_pragma where

data Unit : Set where
  unit : Unit

{-# COMPILE GHC Unit = data () (()) #-}
