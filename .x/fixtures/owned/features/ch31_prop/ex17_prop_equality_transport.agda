{-# OPTIONS --prop #-}
-- feature: prop/limitations
-- expect: reject
-- agda-error: Cannot split on datatype in Prop unless target is in Prop
-- Its eliminator into Set cannot be defined: matching on `refl` is
-- restricted when the target is in Set.
module ch31_prop.ex17_prop_equality_transport where

data _≐_ {A : Set} (x : A) : A → Prop where
  refl : x ≐ x

transport : {A : Set} (P : A → Set) {x y : A} → x ≐ y → P x → P y
transport P refl p = p
