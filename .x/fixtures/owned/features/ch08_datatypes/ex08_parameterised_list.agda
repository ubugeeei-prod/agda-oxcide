-- feature: datatypes/parametrized datatypes
-- expect: accept
-- note: adapted from the Agda user manual (data-types.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch08_datatypes.ex08_parameterised_list where

-- Parameters are declared before the colon and are the same for every
-- constructor.

data List (A : Set) : Set where
  []  : List A
  _∷_ : A → List A → List A

map : {A B : Set} → (A → B) → List A → List B
map f []       = []
map f (x ∷ xs) = f x ∷ map f xs
