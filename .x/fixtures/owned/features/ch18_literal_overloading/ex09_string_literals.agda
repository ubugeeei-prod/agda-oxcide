-- feature: literal_overloading/strings
-- expect: accept
module ch18_literal_overloading.ex09_string_literals where

-- `FROMSTRING` works like `FROMNAT`: with `Agda.Builtin.FromString`, a
-- string literal can denote any type with an `IsString` instance.

open import Agda.Builtin.Char
open import Agda.Builtin.List
open import Agda.Builtin.String
open import Agda.Builtin.Unit
open import Agda.Builtin.Equality
open import Agda.Builtin.FromString

instance
  IsStringString : IsString String
  IsStringString .IsString.Constraint _ = ⊤
  IsStringString .IsString.fromString s = s

  IsStringChars : IsString (List Char)
  IsStringChars .IsString.Constraint _ = ⊤
  IsStringChars .IsString.fromString s = primStringToList s

chars : List Char
chars = "ab"

asString : String
asString = "ab"

same : chars ≡ 'a' ∷ 'b' ∷ []
same = refl
