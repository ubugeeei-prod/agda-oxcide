-- feature: syntactic_sugar/idiom_brackets/limitations
-- expect: reject
-- agda-error: Only regular arguments are allowed in idiom brackets (no implicit
module ch16_syntactic_sugar.ex17_reject_idiom_implicit_application where

-- The top-level application inside idiom brackets cannot contain an
-- implicit argument such as `{A = Nat}`.

open import Agda.Builtin.Nat

data Maybe (A : Set) : Set where
  nothing : Maybe A
  just    : A → Maybe A

pure : {A : Set} → A → Maybe A
pure = just

_<*>_ : {A B : Set} → Maybe (A → B) → Maybe A → Maybe B
just f <*> just a = just (f a)
_      <*> _      = nothing

const : {A B : Set} → A → B → A
const a _ = a

bad : Maybe Nat
bad = (| const {A = Nat} (just 1) (just 2) |)
