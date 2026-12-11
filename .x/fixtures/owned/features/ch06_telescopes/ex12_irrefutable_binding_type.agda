-- feature: telescopes/irrefutable patterns in binding positions
-- expect: accept
-- note: adapted from the Agda user manual (telescopes.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch06_telescopes.ex12_irrefutable_binding_type where

-- An irrefutable pattern in a function type names the components of a
-- pair, so the result type can mention the first component.

open import Agda.Builtin.Sigma

second : {A : Set} {B : A → Set} ((a , _) : Σ A B) → B a
second (_ , b) = b
