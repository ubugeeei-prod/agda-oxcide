{-# OPTIONS --cubical #-}
-- feature: cubical/partial-elements
-- expect: accept
module ch45_cubical.ex45_partial_union_proofs where

-- Proofs of `IsOne φ` are irrelevant. A union of partial elements that
-- cannot pick a side yet is the same at any proof of its formula.

open import Agda.Builtin.Nat
open import ch45_cubical.ex01_path_basics

same : (i : I) (u : Partial i Nat) (v : Partial (~ i) Nat)
       (o o′ : IsOne (i ∨ ~ i)) →
       primPOr i (~ i) u v o ≡ primPOr i (~ i) u v o′
same i u v o o′ = refl
