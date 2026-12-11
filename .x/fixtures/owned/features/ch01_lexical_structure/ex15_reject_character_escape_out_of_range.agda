-- feature: lexical_structure/literals/characters
-- expect: reject
-- agda-error: character literal out of bounds
module ch01_lexical_structure.ex15_reject_character_escape_out_of_range where

-- Numeric escape codes must lie between 0 and 0x10ffff.

open import Agda.Builtin.Char

beyond : Char
beyond = '\x110000'
