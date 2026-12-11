{-# OPTIONS --erasure #-}
-- feature: modalities/positional
-- expect: accept
-- An erased definition inside a module with an erased parameter may use
-- that parameter; its type is `@0 B : @0 Set → Set` from outside.
module ch36_modalities.ex10_positional_erased_parameter where

module M (@0 A : Set) where
  @0 B : Set
  B = A
