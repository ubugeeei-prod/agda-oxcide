-- feature: syntactic_sugar/do_notation
-- expect: reject
-- agda-error: The last statement in a 'do' block must be an expression or an
module ch16_syntactic_sugar.ex11_reject_trailing_bind where

-- A bind needs a continuation, so a block cannot end with `x ← m`.

open import Agda.Builtin.List

_>>=_ : {A B : Set} → List A → (A → List B) → List B
[]       >>= f = []
(x ∷ xs) >>= f = f x

dangling : {A : Set} → List A → List A
dangling xs = do
  x ← xs
