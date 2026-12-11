-- feature: syntactic_sugar/do_notation
-- expect: accept
-- note: adapted from the Agda user manual (syntactic-sugar), MIT license
module ch16_syntactic_sugar.ex04_doblock where

-- A `do` block desugars to whatever `_>>=_` and `_>>_` are in scope; here
-- they are the list monad, written without any type class.

open import Agda.Builtin.Bool
open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

_++_ : {A : Set} → List A → List A → List A
[]       ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

_>>=_ : {A B : Set} → List A → (A → List B) → List B
[]       >>= f = []
(x ∷ xs) >>= f = f x ++ (xs >>= f)

pairs : List Nat → List Nat → List Nat
pairs xs ys = do
  x ← xs
  y ← ys
  x * 10 + y ∷ []

product : pairs (1 ∷ 2 ∷ []) (3 ∷ 4 ∷ []) ≡ 13 ∷ 14 ∷ 23 ∷ 24 ∷ []
product = refl
