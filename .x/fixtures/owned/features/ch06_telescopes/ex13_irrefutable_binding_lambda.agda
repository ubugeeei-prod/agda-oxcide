-- feature: telescopes/irrefutable patterns in binding positions
-- expect: accept
-- note: adapted from the Agda user manual (telescopes.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch06_telescopes.ex13_irrefutable_binding_lambda where

-- Lambda binders accept irrefutable patterns too.

open import Agda.Builtin.Sigma

second : {A : Set} {B : A → Set} ((a , _) : Σ A B) → B a
second = λ (_ , b) → b
