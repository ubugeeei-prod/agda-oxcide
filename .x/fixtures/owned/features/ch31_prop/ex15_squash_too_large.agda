{-# OPTIONS --prop #-}
-- feature: prop/squash
-- expect: reject
-- agda-error: [ConstructorDoesNotFitInData]
-- A constructor argument from a higher universe than the Prop's level is
-- rejected.
module ch31_prop.ex15_squash_too_large where

data Big : Prop where
  big : Set → Big
