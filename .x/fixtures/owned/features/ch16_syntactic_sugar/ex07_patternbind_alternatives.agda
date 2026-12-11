-- feature: syntactic_sugar/do_notation/desugaring
-- expect: accept
-- note: adapted from the Agda user manual (syntactic-sugar), MIT license
module ch16_syntactic_sugar.ex07_patternbind_alternatives where

-- `p ← m where pᵢ → mᵢ` desugars to `m >>= λ where p → …; pᵢ → mᵢ`; the
-- `where` clauses handle the patterns that `p` misses.

open import Agda.Builtin.Bool
open import Agda.Builtin.List
open import Agda.Builtin.Equality

_++_ : {A : Set} → List A → List A → List A
[]       ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

_>>=_ : {A B : Set} → List A → (A → List B) → List B
[]       >>= f = []
(x ∷ xs) >>= f = f x ++ (xs >>= f)

filter : {A : Set} → (A → Bool) → List A → List A
filter p xs = do
  x    ← xs
  true ← p x ∷ []
    where false → []
  x ∷ []

not : Bool → Bool
not true  = false
not false = true

kept : filter not (true ∷ false ∷ false ∷ []) ≡ false ∷ false ∷ []
kept = refl
