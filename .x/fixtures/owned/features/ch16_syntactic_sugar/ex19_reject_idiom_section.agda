-- feature: syntactic_sugar/idiom_brackets/limitations
-- expect: reject
-- agda-error: Naked sections are not allowed in idiom brackets
module ch16_syntactic_sugar.ex19_reject_idiom_section where

-- Operator sections cannot appear immediately inside idiom brackets.

open import Agda.Builtin.Nat

data Maybe (A : Set) : Set where
  nothing : Maybe A
  just    : A → Maybe A

pure : {A : Set} → A → Maybe A
pure = just

_<*>_ : {A B : Set} → Maybe (A → B) → Maybe A → Maybe B
just f <*> just a = just (f a)
_      <*> _      = nothing

bad : Maybe (Nat → Nat)
bad = (| _+ just 1 |)
