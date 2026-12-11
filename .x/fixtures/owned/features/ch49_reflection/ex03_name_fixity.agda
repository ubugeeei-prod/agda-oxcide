-- feature: reflection/names
-- expect: accept
module ch49_reflection.ex03_name_fixity where

-- `primQNameFixity` reports the declared fixity of a name.

open import Agda.Builtin.Equality
open import Agda.Builtin.Reflection

infixl 6 _⊕_

_⊕_ : Set → Set → Set
A ⊕ _ = A

fixityOfPlus : primQNameFixity (quote _⊕_) ≡ fixity left-assoc (related 6.0)
fixityOfPlus = refl

fixityOfPlain : primQNameFixity (quote Name) ≡ fixity non-assoc unrelated
fixityOfPlain = refl
