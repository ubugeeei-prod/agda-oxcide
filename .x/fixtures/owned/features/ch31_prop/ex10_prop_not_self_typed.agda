{-# OPTIONS --prop #-}
-- feature: prop/hierarchy
-- expect: reject
-- agda-error: [ConstructorDoesNotFitInData]
-- `Prop` is not an element of itself: a Prop record cannot have a field
-- of type `Prop`.
module ch31_prop.ex10_prop_not_self_typed where

record Wrap : Prop where
  field inner : Prop
