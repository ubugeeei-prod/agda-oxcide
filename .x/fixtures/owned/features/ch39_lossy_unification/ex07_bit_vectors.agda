{-# OPTIONS --lossy-unification #-}
-- feature: lossy_unification/drawbacks
-- expect: accept
-- With the heuristic, the lengths `m` and `n` of `vector` are read off the
-- unreduced index `m + n`, which may surprise a reader.
-- note: adapted from the Agda user manual (lossy-unification), MIT license
module ch39_lossy_unification.ex07_bit_vectors where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

private variable
  m n : Nat

infixr 5 _∷_ _++_

data Bit-vector : Nat → Set where
  []  : Bit-vector 0
  _∷_ : Bool → Bit-vector n → Bit-vector (suc n)

_++_ : Bit-vector m → Bit-vector n → Bit-vector (m + n)
[]       ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

replicate : ∀ n → Bool → Bit-vector n
replicate zero    x = []
replicate (suc n) x = x ∷ replicate n x

vector : Bit-vector (m + n)
vector {m = m} {n = n} = replicate m true ++ replicate n false

ex₁ : Bit-vector (0 + 1)
ex₁ = vector

ex₂ : Bit-vector (1 + 0)
ex₂ = vector

ex₃ : Bit-vector ((0 + 1) + (1 + 0))
ex₃ = xs ++ xs
  where
  xs = vector

ex₄ : Bit-vector ((0 + 1) + (1 + 0))
ex₄ = xs ++ xs
  where
  xs = vector {m = _}
