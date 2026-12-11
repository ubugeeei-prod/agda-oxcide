-- feature: datatypes/simple datatypes
-- expect: accept
-- note: adapted from the Agda user manual (data-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch08_datatypes.ex02_booleans_and_unit where

-- Truth values have two constructors; the trivially true proposition has
-- exactly one.

data Bool : Set where
  true  : Bool
  false : Bool

data True : Set where
  tt : True

not : Bool → Bool
not true  = false
not false = true
