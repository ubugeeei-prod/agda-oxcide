-- feature: syntactic_sugar/idiom_brackets
-- expect: accept
module ch16_syntactic_sugar.ex20_idiom_choice_association where

-- Alternatives associate to the right independently of the choice
-- operator's fixity. Both bracket spellings can be nested.

open import Agda.Builtin.Equality
open import Agda.Builtin.Nat

pure : Nat → Nat
pure n = n

_<*>_ : Nat → Nat → Nat
m <*> n = m + n

infixl 3 _<|>_
_<|>_ : Nat → Nat → Nat
m <|> n = m + m + n

right : ⦇ 1 | (| 2 |) | 3 ⦈ ≡ 9
right = refl
