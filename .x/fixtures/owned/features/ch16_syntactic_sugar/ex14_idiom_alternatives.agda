-- feature: syntactic_sugar/idiom_brackets
-- expect: accept
module ch16_syntactic_sugar.ex14_idiom_alternatives where

-- With `_<|>_` in scope, `(| e₁ a | e₂ b |)` desugars to
-- `(pure e₁ <*> a) <|> (pure e₂ <*> b)`.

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

infixr 3 _<|>_
_<|>_ : {A : Set} → Maybe A → Maybe A → Maybe A
just a  <|> _ = just a
nothing <|> m = m

pred : Nat → Nat
pred zero    = zero
pred (suc n) = n

fallback : (| suc nothing | pred (just 5) | suc (just 0) |) ≡ just 4
fallback = refl
