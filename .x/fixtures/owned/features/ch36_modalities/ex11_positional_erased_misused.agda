{-# OPTIONS --erasure #-}
-- feature: modalities/positional
-- expect: reject
-- agda-error: [VariableIsErased]
-- A non-erased definition in the same module may not use the erased
-- parameter.
module ch36_modalities.ex11_positional_erased_misused where

module M (@0 A : Set) where
  B : Set
  B = A
