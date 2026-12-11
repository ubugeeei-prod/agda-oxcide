-- feature: lexical_structure/literals/characters
-- expect: accept
module ch01_lexical_structure.ex14_character_literals where

-- Character literals hold one unicode character or an escape: decimal,
-- hexadecimal (`\x`), single-letter, or ASCII control-code names.

open import Agda.Builtin.Char
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

allChar : primCharToNat '∀' ≡ 0x2200
allChar = refl

hexEscape : '\x2200' ≡ '∀'
hexEscape = refl

decimalEscape : '\32' ≡ ' '
decimalEscape = refl

controlName : primCharToNat '\ESC' ≡ 27
controlName = refl

newline : '\n' ≡ '\LF'
newline = refl

letters : primCharToNat '\a' + primCharToNat '\DEL' ≡ 134
letters = refl

singleQuote : primCharToNat '\'' ≡ 39
singleQuote = refl

doubleQuote : primCharToNat '"' ≡ 34
doubleQuote = refl

backslash : primCharToNat '\\' ≡ 92
backslash = refl
