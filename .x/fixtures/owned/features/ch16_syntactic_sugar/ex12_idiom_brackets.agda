-- feature: syntactic_sugar/idiom_brackets
-- expect: accept
module ch16_syntactic_sugar.ex12_idiom_brackets where

-- `(| e a₁ … aₙ |)` desugars to `pure e <*> a₁ <*> … <*> aₙ`, using the
-- `pure` and `_<*>_` in scope.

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

add3 : Nat → Nat → Nat → Nat
add3 a b c = a + b + c

applied : (| add3 (just 1) (just 2) (just 3) |) ≡ just 6
applied = refl

failed : (| add3 (just 1) nothing (just 3) |) ≡ nothing
failed = refl
