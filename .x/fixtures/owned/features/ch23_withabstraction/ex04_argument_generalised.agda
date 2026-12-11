-- feature: with_abstraction/generalisation
-- expect: accept
-- Argument types are generalised too: `h` changes type in each branch.
module ch23_withabstraction.ex04_argument_generalised where

open import Agda.Builtin.Bool
open import Agda.Builtin.List
open import Agda.Builtin.Nat

filter : {A : Set} → (A → Bool) → List A → List A
filter p [] = []
filter p (x ∷ xs) with p x
... | true  = x ∷ filter p xs
... | false = filter p xs

data NonEmpty {A : Set} : List A → Set where
  cons : {x : A} {xs : List A} → NonEmpty (x ∷ xs)

head : {A : Set} (xs : List A) → NonEmpty xs → A
head (x ∷ xs) cons = x

first-kept : {A : Set} (p : A → Bool) (x : A) (xs : List A) →
             NonEmpty (filter p (x ∷ xs)) → A
first-kept p x xs h with p x
... | true  = x
... | false = head (filter p xs) h
