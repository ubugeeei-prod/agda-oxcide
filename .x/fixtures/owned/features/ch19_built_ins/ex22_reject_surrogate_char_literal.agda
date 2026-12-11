-- feature: built_ins/strings
-- expect: reject
-- agda-error: Invalid character literal '\55296' (surrogate code points are not
module ch19_built_ins.ex22_reject_surrogate_char_literal where

-- Surrogate code points (U+D800 to U+DFFF) are not valid characters, so a
-- character literal cannot denote one.

open import Agda.Builtin.Char

highSurrogate : Char
highSurrogate = '\xD800'
