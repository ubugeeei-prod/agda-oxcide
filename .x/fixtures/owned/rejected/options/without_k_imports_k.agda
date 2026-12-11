-- Pinned Agda 2.8.0 rejects this module with [CoInfectiveImport].

{-# OPTIONS --without-K #-}

-- The imported module proves uniqueness of identity proofs with K.
module without_k_imports_k where

open import imported.k_helper
