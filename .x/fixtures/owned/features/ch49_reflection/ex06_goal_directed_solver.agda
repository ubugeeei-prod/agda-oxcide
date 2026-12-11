-- feature: reflection/macros
-- expect: accept
-- note: adapted from the Agda user manual (reflection), MIT license
module ch49_reflection.ex06_goal_directed_solver where

-- A macro can inspect the type of its hole with `inferType` and choose a
-- term for it. This one fills any goal by applying an axiom to it.

open import Agda.Builtin.List
open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

postulate
  oracle : (A : Set) → A

macro
  byOracle : Term → TC ⊤
  byOracle hole =
    bindTC (inferType hole) λ goal →
    unify hole (def (quote oracle)
      (arg (arg-info visible (modality relevant quantity-ω)) goal ∷ []))

postulate
  Secret : Set

found : Secret
found = byOracle
