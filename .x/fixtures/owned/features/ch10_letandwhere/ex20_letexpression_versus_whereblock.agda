-- feature: letandwhere/more examples
-- expect: accept
-- note: adapted from the Agda user manual (let-and-where.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch10_letandwhere.ex20_letexpression_versus_whereblock where

-- The same local helper written with a let-expression, with an inferred
-- signature, and with a where-block.

open import Agda.Builtin.List

_++_ : {A : Set} → List A → List A → List A
[]       ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

map : {A B : Set} → (A → B) → List A → List B
map f []       = []
map f (x ∷ xs) = f x ∷ map f xs

[_] : {A : Set} → A → List A
[ x ] = x ∷ []

tw-map : {A : Set} → List A → List (List A)
tw-map {A} xs = let twice : List A → List A
                    twice xs = xs ++ xs
                in  map (λ x → twice [ x ]) xs

tw-map′ : {A : Set} → List A → List (List A)
tw-map′ {A} xs = let twice : _
                     twice xs = xs ++ xs
                 in  map (λ x → twice [ x ]) xs

tw-map″ : {A : Set} → List A → List (List A)
tw-map″ {A} xs = map (λ x → twice [ x ]) xs
  where twice : List A → List A
        twice xs = xs ++ xs
