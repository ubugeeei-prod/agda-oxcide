{-# OPTIONS --safe #-}
-- feature: safe_agda/coinfective
-- expect: reject
-- agda-error: Importing module ch33_safe_agda.ex26_unsafe_helper not using the
-- --safe is coinfective: a safe module may only import modules that are
-- also declared safe.
module ch33_safe_agda.ex27_safe_imports_unsafe where

open import ch33_safe_agda.ex26_unsafe_helper
