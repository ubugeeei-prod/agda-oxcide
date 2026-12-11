-- feature: syntactic_sugar/idiom_brackets
-- expect: accept
module ch16_syntactic_sugar.ex13_unicode_idiom_brackets where

-- The lens brackets `⦇` (U+2987) and `⦈` (U+2988) are the same notation,
-- and an operator application inside them lifts the operator.

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data Maybe (A : Set) : Set where
  nothing : Maybe A
  just    : A → Maybe A

pure : {A : Set} → A → Maybe A
pure = just

infixl 4 _<*>_
_<*>_ : {A B : Set} → Maybe (A → B) → Maybe A → Maybe B
just f <*> just a = just (f a)
_      <*> _      = nothing

if_then_else_ : {A : Set} → Bool → A → A → A
if true  then x else y = x
if false then x else y = y

sum : ⦇ just 2 + just 3 ⦈ ≡ just 5
sum = refl

choice : ⦇ if just false then just 1 else just 2 ⦈ ≡ just 2
choice = refl
