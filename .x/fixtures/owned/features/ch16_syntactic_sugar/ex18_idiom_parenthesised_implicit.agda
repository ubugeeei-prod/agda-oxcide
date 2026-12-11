-- feature: syntactic_sugar/idiom_brackets/limitations
-- expect: accept
module ch16_syntactic_sugar.ex18_idiom_parenthesised_implicit where

-- Parenthesising the pure head allows implicit arguments:
-- `(| (const {A = Nat}) a b |)` is `pure (const {A = Nat}) <*> a <*> b`.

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

const : {A B : Set} → A → B → A
const a _ = a

good : (| (const {A = Nat}) (just 1) (just 2) |) ≡ just 1
good = refl
