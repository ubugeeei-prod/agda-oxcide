-- feature: lossy_unification/drawbacks
-- expect: reject
-- agda-error: [UnsolvedMetaVariables]
-- Without the flag, `Bit-vector (0 + 1)` reduces to `Bit-vector 1`, and
-- `m + n = 1` does not determine `m` and `n`.
module ch39_lossy_unification.ex08_bit_vectors_default where

open import Agda.Builtin.Bool
open import Agda.Builtin.Nat

private variable
  m n : Nat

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
