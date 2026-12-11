{-# OPTIONS --prop #-}
-- feature: prop/usage
-- expect: accept
-- When the target is itself a Prop, matching on Prop data is allowed.
module ch31_prop.ex07_match_into_prop where

data Either (P Q : Prop) : Prop where
  left  : P → Either P Q
  right : Q → Either P Q

swap : {P Q : Prop} → Either P Q → Either Q P
swap (left p)  = right p
swap (right q) = left q
