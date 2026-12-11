-- feature: mixfix_operators/name_parts
-- expect: accept
-- note: adapted from the Agda user manual (mixfix-operators), MIT license
module ch14_mixfix_operators.ex04_operator_constructors where

-- Constructor names may be operators too, and they keep operator form in
-- patterns.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data List (A : Set) : Set where
  nil : List A
  _∷_ : A → List A → List A

head0 : List Nat → Nat
head0 nil      = 0
head0 (x ∷ xs) = x

first : head0 (7 ∷ nil) ≡ 7
first = refl
