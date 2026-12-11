-- feature: built_ins/unit
-- expect: accept
module ch19_built_ins.ex01_unit_binding where

-- `UNIT` binds a record type with no fields. Like any such record it has
-- eta: every value is definitionally `tt`.

data _≡_ {A : Set} (x : A) : A → Set where
  refl : x ≡ x

infix 4 _≡_

record ⊤ : Set where
  constructor tt

{-# BUILTIN UNIT ⊤ #-}

unique : (u : ⊤) → u ≡ tt
unique u = refl
