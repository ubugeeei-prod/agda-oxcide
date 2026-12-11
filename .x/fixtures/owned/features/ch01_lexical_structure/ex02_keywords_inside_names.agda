-- feature: lexical_structure/names
-- expect: accept
-- note: adapted from the Agda user manual (lexical-structure), MIT license
module ch01_lexical_structure.ex02_keywords_inside_names where

-- Keywords and symbols such as `data`, `=`, and `:` are reserved only as whole
-- name parts; together with other characters they form ordinary names.

open import Agda.Builtin.Nat

data? : Set
data? = Nat

x=y : Nat
x=y = 0

:: : Nat → Nat
:: n = suc n

0b : Nat
0b = 1

λx : Nat
λx = :: x=y
