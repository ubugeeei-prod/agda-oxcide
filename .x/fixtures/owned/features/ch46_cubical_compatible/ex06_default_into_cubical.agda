{-# OPTIONS --cubical #-}
-- feature: cubical-compatible/import
-- expect: reject
-- agda-error: using the --cubical-compatible flag from a module which does.
module ch46_cubical_compatible.ex06_default_into_cubical where

-- A module that may use K cannot be imported into Cubical Agda.

open import ch46_cubical_compatible.ex05_default_library
