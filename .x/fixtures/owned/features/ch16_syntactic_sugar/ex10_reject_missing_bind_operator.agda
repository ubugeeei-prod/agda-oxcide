-- feature: syntactic_sugar/do_notation
-- expect: reject
-- agda-error: _>>=_ needs to be in scope to desugar 'do' block
module ch16_syntactic_sugar.ex10_reject_missing_bind_operator where

-- `do` is desugared before scope checking, so a bind needs some `_>>=_` in
-- scope; here there is none.

open import Agda.Builtin.List

copy : {A : Set} → List A → List A
copy xs = do
  x ← xs
  x ∷ []
