-- feature: lexical_structure/comments
-- expect: accept
-- note: adapted from the Agda user manual (lexical-structure), MIT license
module ch01_lexical_structure.ex19_comments where

-- Line comments start with `--`; block comments `{- … -}` nest; comment
-- markers inside a string literal are ordinary characters.

open import Agda.Builtin.String
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

{- Here is a {- nested -}
   comment -}
s : String --line comment {-
s = "{- not a comment -}"

length : primStringToList s ≡ primStringToList "{- not a comment -}"
length = refl

n : Nat {- inline block comment -} -- followed by a line comment
n = 1
