-- feature: lexical_structure/literals/integers
-- expect: accept
module ch01_lexical_structure.ex10_integer_literals where

-- Natural number literals may be decimal, hexadecimal (`0x`), or binary
-- (`0b`), with `_` separating digit groups.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

hex : 0xF0 ≡ 240
hex = refl

hexUpper : 0xFF ≡ 255
hexUpper = refl

binary : 0b11001001 ≡ 201
binary = refl

grouped : 1_000_000 ≡ 1000000
grouped = refl

groupedBinary : 0b0100_1000 ≡ 72
groupedBinary = refl
