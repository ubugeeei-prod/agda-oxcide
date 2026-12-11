{-# OPTIONS --safe #-}
-- feature: safe_agda/coinfective
-- expect: accept
-- Importing a module that is itself declared --safe is fine.
module ch33_safe_agda.ex28_safe_imports_safe where

open import ch33_safe_agda.ex01_checked_features_only

four : _
four = double 2
