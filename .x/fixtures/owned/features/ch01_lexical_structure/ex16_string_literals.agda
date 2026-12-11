-- feature: lexical_structure/literals/strings
-- expect: accept
-- note: adapted from the Agda user manual (lexical-structure), MIT license
module ch01_lexical_structure.ex16_string_literals where

-- String literals follow the character rules, except that `"` is escaped
-- and `'` is not.

open import Agda.Builtin.String
open import Agda.Builtin.Char
open import Agda.Builtin.List
open import Agda.Builtin.Equality

greeting : String
greeting = "Привет \"мир\"\n"

characters : primStringToList "a\"'\t\x41" ≡ 'a' ∷ '"' ∷ '\'' ∷ '\t' ∷ 'A' ∷ []
characters = refl
