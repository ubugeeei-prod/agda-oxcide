-- feature: instance_arguments/backtracking
-- expect: reject
-- agda-error: [UnsolvedConstraints]
-- Without backtracking, the `zero` and `suc` membership instances overlap
-- for `1 ∈ 1 ∷ …`.
-- note: adapted from the Agda user manual (instance-arguments), MIT license
module ch38_instancearguments.ex18_no_backtracking where

open import Agda.Builtin.List
open import Agda.Builtin.Nat

it : {A : Set} → {{A}} → A
it {{x}} = x

infix 4 _∈_
data _∈_ {A : Set} (x : A) : List A → Set where
  instance
    zero : ∀ {xs} → x ∈ x ∷ xs
    suc  : ∀ {y xs} → {{x ∈ xs}} → x ∈ y ∷ xs

ex₁ : 3 ∈ 1 ∷ 2 ∷ 3 ∷ 4 ∷ []
ex₁ = it
