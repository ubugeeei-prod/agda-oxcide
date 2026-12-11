{-# OPTIONS --without-K #-}
-- feature: without_k/infective
-- expect: reject
-- agda-error: [CoInfectiveImport]
-- note: A --without-K module may only import --without-K modules, so K
-- note: cannot be laundered in through an import.
module ch32_without_k.ex11_k_helper_imported where

open import ch32_without_k.ex10_k_helper
