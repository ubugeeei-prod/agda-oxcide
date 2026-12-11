-- feature: datatypes/indexed datatypes
-- expect: accept
-- note: adapted from the Agda user manual (data-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch08_datatypes.ex10_indexed_vector where

-- Indices are declared after the colon and may differ between
-- constructors; the index `n` is bound in the constructor itself.

open import Agda.Builtin.Nat

data Vector (A : Set) : Nat → Set where
  []  : Vector A zero
  _∷_ : {n : Nat} → A → Vector A n → Vector A (suc n)

head : {A : Set} {n : Nat} → Vector A (suc n) → A
head (x ∷ _) = x
