-- feature: reflection/tc-monad
-- expect: accept
module ch49_reflection.ex20_value_term_roundtrip where

-- `quoteTC` and `unquoteTC` convert between values and reflected terms
-- inside a metaprogram.

open import Agda.Builtin.Equality
open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

roundTrip : Term → TC ⊤
roundTrip hole =
  bindTC (quoteTC (2 + 3)) λ t →
  bindTC (unquoteTC {A = Nat} t) λ n →
  bindTC (quoteTC (suc n)) (unify hole)

six : unquote roundTrip ≡ 6
six = refl
