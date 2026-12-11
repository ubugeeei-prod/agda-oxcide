-- feature: built_ins/equality
-- expect: reject
-- agda-error: The builtin EQUALITY must be a datatype with a single constructor
module ch19_built_ins.ex25_reject_equality_two_constructors where

-- An identity type has exactly one constructor, `refl`.

data _≡_ {A : Set} (x : A) : A → Set where
  refl  : x ≡ x
  other : x ≡ x

{-# BUILTIN EQUALITY _≡_ #-}
