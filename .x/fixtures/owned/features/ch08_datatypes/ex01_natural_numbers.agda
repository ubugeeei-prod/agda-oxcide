-- feature: datatypes/simple datatypes
-- expect: accept
-- note: adapted from the Agda user manual (data-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch08_datatypes.ex01_natural_numbers where

-- A simple datatype lists its constructors; each constructor's type ends
-- in the datatype being defined.

data Nat : Set where
  zero : Nat
  suc  : Nat → Nat

three : Nat
three = suc (suc (suc zero))
