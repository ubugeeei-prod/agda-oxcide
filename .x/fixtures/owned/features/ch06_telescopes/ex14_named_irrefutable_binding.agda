-- feature: telescopes/irrefutable patterns in binding positions
-- expect: accept
-- note: adapted from the Agda user manual (telescopes.lagda.rst), MIT license
-- note: Copyright (c) 2005-2025 remains with the authors.
module ch06_telescopes.ex14_named_irrefutable_binding where

-- An as-pattern names the whole argument while also taking it apart.
-- This states η-equality for pairs.

open import Agda.Builtin.Equality
open import Agda.Builtin.Sigma

eta : {A : Set} {B : A → Set} (p@(a , b) : Σ A B) → p ≡ (a , b)
eta p = refl
