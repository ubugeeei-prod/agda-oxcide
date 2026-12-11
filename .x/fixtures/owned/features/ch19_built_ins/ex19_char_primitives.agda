-- feature: built_ins/characters
-- expect: accept
module ch19_built_ins.ex19_char_primitives where

-- Character primitives follow Haskell's `Data.Char`. `primNatToChar`
-- reduces modulo 0x110000 and maps surrogate code points to U+FFFD.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat
open import Agda.Builtin.Char
open import Agda.Builtin.Char.Properties
open import Agda.Builtin.Equality

lower : primIsLower 'q' ≡ true
lower = refl

digit : primIsDigit '7' ≡ true
digit = refl

upper : primToUpper 'q' ≡ 'Q'
upper = refl

code : primCharToNat 'A' ≡ 65
code = refl

wrapped : primNatToChar (0x110000 + 65) ≡ 'A'
wrapped = refl

surrogate : primNatToChar 0xD800 ≡ '\xFFFD'
surrogate = refl

injective : ∀ a b → primCharToNat a ≡ primCharToNat b → a ≡ b
injective = primCharToNatInjective
