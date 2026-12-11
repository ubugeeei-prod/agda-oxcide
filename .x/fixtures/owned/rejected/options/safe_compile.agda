-- Pinned Agda 2.8.0 rejects this module with [PragmaCompiled].

{-# OPTIONS --safe #-}

module safe_compile where

data Unit : Set where
  unit : Unit

{-# COMPILE GHC Unit = data () (()) #-}
