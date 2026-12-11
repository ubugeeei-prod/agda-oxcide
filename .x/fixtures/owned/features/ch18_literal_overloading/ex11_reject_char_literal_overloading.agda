-- feature: literal_overloading/restrictions
-- expect: reject
-- agda-error: Char != Letter
module ch18_literal_overloading.ex11_reject_char_literal_overloading where

-- Only integer and string literals can be overloaded; a character literal
-- is always a built-in `Char`, even with `fromString` in scope.

open import Agda.Builtin.Char
open import Agda.Builtin.String
open import Agda.Builtin.Unit
open import Agda.Builtin.FromString

data Letter : Set where
  letter : Char → Letter

instance
  IsStringLetter : IsString Letter
  IsStringLetter .IsString.Constraint _ = ⊤
  IsStringLetter .IsString.fromString _ = letter 'x'

viaString : Letter
viaString = "a"

viaChar : Letter
viaChar = 'a'
