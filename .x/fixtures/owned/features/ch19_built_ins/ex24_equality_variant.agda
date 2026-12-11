-- feature: built_ins/equality
-- expect: accept
-- note: adapted from the Agda user manual (built-ins), MIT license
module ch19_built_ins.ex24_equality_variant where

-- Other flavours of the identity type are accepted too, such as one with
-- both endpoints as indices and an explicit argument to `refl`.

data _≡_ {A : Set} : (x y : A) → Set where
  refl : (x : A) → x ≡ x

{-# BUILTIN EQUALITY _≡_ #-}

sym : {A : Set} {x y : A} → x ≡ y → y ≡ x
sym (refl x) = refl x
