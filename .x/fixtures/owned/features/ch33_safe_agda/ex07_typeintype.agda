{-# OPTIONS --safe --type-in-type #-}
-- feature: safe_agda/type_in_type
-- expect: reject
-- agda-error: --type-in-type
-- --type-in-type makes Set : Set, enabling the Girard–Hurkens paradox.
module ch33_safe_agda.ex07_typeintype where

U : Set
U = Set
