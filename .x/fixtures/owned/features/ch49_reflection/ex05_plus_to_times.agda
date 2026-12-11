-- feature: reflection/macros
-- expect: accept
-- note: adapted from the Agda user manual (reflection), MIT license
module ch49_reflection.ex05_plus_to_times where

-- A macro receives its arguments quoted and a hole for its result. This
-- one rewrites a sum into a product before the term is checked.

open import Agda.Builtin.Equality
open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

macro
  plusToTimes : Term → Term → TC ⊤
  plusToTimes (def (quote _+_) (a ∷ b ∷ [])) hole =
    unify hole (def (quote _*_) (a ∷ b ∷ []))
  plusToTimes v hole = unify hole v

times : (a b : Nat) → plusToTimes (a + b) ≡ a * b
times a b = refl
