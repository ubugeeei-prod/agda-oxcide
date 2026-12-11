-- feature: core_language/internal syntax
-- expect: accept
module ch02_core_language.ex22_overloaded_constructors where

-- Two data types may share a constructor name. The expected type decides
-- which constructor is meant.

data Light : Set where
  on off : Light

data Switch : Set where
  on off : Switch

lamp : Light
lamp = on

wall : Switch
wall = on
