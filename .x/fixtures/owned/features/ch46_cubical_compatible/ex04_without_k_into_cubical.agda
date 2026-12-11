{-# OPTIONS --cubical #-}
-- feature: cubical-compatible/import
-- expect: reject
-- agda-error: using the --cubical-compatible flag from a module which does.
module ch46_cubical_compatible.ex04_without_k_into_cubical where

-- --without-K alone is not enough: a --cubical module cannot import it.

open import ch46_cubical_compatible.ex03_without_k_library
