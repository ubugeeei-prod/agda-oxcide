{-# OPTIONS --prop #-}
-- feature: prop/hierarchy
-- expect: reject
-- agda-error: [UnequalSorts]
-- `Prop` lives in `Set₁`, not in `Set`; the hierarchy is predicative.
module ch31_prop.ex09_prop_not_small where

P : Set
P = Prop
