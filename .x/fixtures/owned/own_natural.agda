{-# OPTIONS --safe --without-K #-}
module own_natural where

-- Nothing else binds NATURAL here, so a datatype of the right shape can be
-- bound, with its constructors in either order.
data N : Set where
  s : N → N
  z : N

{-# BUILTIN NATURAL N #-}

data _≡_ {A : Set} (x : A) : A → Set where
  refl : x ≡ x

{-# BUILTIN EQUALITY _≡_ #-}

three : N
three = 3

three-is-numeral : three ≡ s (s (s z))
three-is-numeral = refl
