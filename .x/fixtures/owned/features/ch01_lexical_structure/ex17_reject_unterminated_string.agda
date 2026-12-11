-- feature: lexical_structure/literals/strings
-- expect: reject
-- agda-error: Lexical error in string or character literal: unexpected end of file
module ch01_lexical_structure.ex17_reject_unterminated_string where

-- A string literal runs until its closing quote; without one, the lexer
-- reaches the end of the file inside the literal.

open import Agda.Builtin.String

broken : String
broken = "no closing quote
