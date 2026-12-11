-- Pinned Agda 2.8.0 rejects this module with [CoInfectiveImport].

{-# OPTIONS --cubical-compatible #-}

-- --without-K alone does not make a module usable from --cubical-compatible.
module cubical_compatible_imports_without_k where

open import imported.without_k_helper
