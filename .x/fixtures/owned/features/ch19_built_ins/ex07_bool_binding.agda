-- feature: built_ins/booleans
-- expect: accept
module ch19_built_ins.ex07_bool_binding where

-- Booleans need `BOOL`, `TRUE`, and `FALSE`: Agda cannot guess which
-- constructor is which. Here the constructors have unusual names and order.

data Bool : Set where
  yes no : Bool

{-# BUILTIN BOOL  Bool #-}
{-# BUILTIN FALSE no   #-}
{-# BUILTIN TRUE  yes  #-}

data Nat : Set where
  zero : Nat
  suc  : Nat → Nat

{-# BUILTIN NATURAL Nat #-}

_==_ : Nat → Nat → Bool
zero  == zero  = yes
suc n == suc m = n == m
_     == _     = no

{-# BUILTIN NATEQUALS _==_ #-}

data _≡_ {A : Set} (x : A) : A → Set where
  refl : x ≡ x

infix 4 _≡_

fastEquality : 123456 == 123456 ≡ yes
fastEquality = refl
