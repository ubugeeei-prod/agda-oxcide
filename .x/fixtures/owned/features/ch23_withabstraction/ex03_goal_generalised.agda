-- feature: with_abstraction/generalisation
-- expect: accept
-- The goal is generalised over the scrutinee, so matching on `p x` lets
-- `filter p (x ∷ xs)` in the goal reduce in each branch.
module ch23_withabstraction.ex03_goal_generalised where

open import Agda.Builtin.Bool
open import Agda.Builtin.List

filter : {A : Set} → (A → Bool) → List A → List A
filter p [] = []
filter p (x ∷ xs) with p x
... | true  = x ∷ filter p xs
... | false = filter p xs

data All {A : Set} (P : A → Set) : List A → Set where
  []  : All P []
  _∷_ : {x : A} {xs : List A} → P x → All P xs → All P (x ∷ xs)

kept : {A : Set} (p : A → Bool) (xs : List A) →
       All (λ _ → Bool) (filter p xs)
kept p [] = []
kept p (x ∷ xs) with p x
... | true  = true ∷ kept p xs
... | false = kept p xs
