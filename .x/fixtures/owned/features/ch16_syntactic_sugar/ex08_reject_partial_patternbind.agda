-- feature: syntactic_sugar/do_notation/desugaring
-- expect: reject
-- agda-error: Incomplete pattern matching
module ch16_syntactic_sugar.ex08_reject_partial_patternbind where

-- The `where` clauses may be omitted only when the bind pattern is
-- exhaustive; `true ←` alone leaves `false` uncovered.

open import Agda.Builtin.Bool
open import Agda.Builtin.List

_>>=_ : {A B : Set} → List A → (A → List B) → List B
[]       >>= f = []
(x ∷ xs) >>= f = f x

onlyTrue : List Bool → List Bool
onlyTrue xs = do
  true ← xs
  true ∷ []
