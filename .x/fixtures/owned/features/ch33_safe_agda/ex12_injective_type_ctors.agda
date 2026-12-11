{-# OPTIONS --safe --injective-type-constructors #-}
-- feature: safe_agda/injective_type_constructors
-- expect: reject
-- agda-error: --injective-type-constructors
-- --injective-type-constructors together with excluded middle is
-- inconsistent.
module ch33_safe_agda.ex12_injective_type_ctors where

data Unit : Set where
  unit : Unit
