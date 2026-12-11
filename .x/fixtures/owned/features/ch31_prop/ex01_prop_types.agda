{-# OPTIONS --prop #-}
-- feature: prop/usage
-- expect: accept
-- Data and record types may be declared in `Prop`, the sort of
-- definitionally proof-irrelevant propositions.
module ch31_prop.ex01_prop_types where

data ⊥ : Prop where

record ⊤ : Prop where
  constructor tt

data Either (P Q : Prop) : Prop where
  left  : P → Either P Q
  right : Q → Either P Q
