{-# OPTIONS --cumulativity #-}
-- feature: cumulativity/basics
-- expect: reject
-- agda-error: [NotLeqSort]
-- Subtyping goes only upward: a type in `Set₁` is not in `Set`.
module ch30_cumulativity.ex04_no_lowering where

small : Set
small = Set
