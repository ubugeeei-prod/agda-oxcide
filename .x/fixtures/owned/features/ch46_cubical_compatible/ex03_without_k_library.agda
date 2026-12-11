{-# OPTIONS --without-K #-}
-- feature: cubical-compatible/import
-- expect: accept
module ch46_cubical_compatible.ex03_without_k_library where

-- A module that disables K, but does not generate Cubical support code.

data Colour : Set where
  red green : Colour
