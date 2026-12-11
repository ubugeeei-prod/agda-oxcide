{-# OPTIONS --safe #-}
-- feature: reflection/tc-monad
-- expect: reject
-- agda-error: Cannot postulate Anything with safe flag
module ch49_reflection.ex19_axiom_under_safe where

-- `declarePostulate` would add an axiom, so it fails under --safe.

open import Agda.Builtin.Reflection
open import Agda.Builtin.Unit

assume : Name → TC ⊤
assume n = bindTC (quoteTC Set) λ type →
  declarePostulate (arg (arg-info visible (modality relevant quantity-ω)) n) type

unquoteDecl Anything = assume Anything
