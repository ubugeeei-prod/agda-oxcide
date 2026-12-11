{-# OPTIONS --cubical-compatible #-}
-- feature: cubical-compatible/coinfective
-- expect: reject
-- agda-error: using the --cubical-compatible flag from a module which does.
module ch46_cubical_compatible.ex09_compatible_imports_without_k where

-- The converse fails: a --cubical-compatible module may import only
-- modules that are --cubical-compatible too.

open import ch46_cubical_compatible.ex03_without_k_library
