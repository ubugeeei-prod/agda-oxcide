-- feature: reflection/terms
-- expect: accept
module ch49_reflection.ex04_quoted_terms where

-- `quoteTerm` produces the reflected syntax of a term. Variables are de
-- Bruijn indices, and arguments carry visibility and modality.

open import Agda.Builtin.Equality
open import Agda.Builtin.List
open import Agda.Builtin.Nat
open import Agda.Builtin.Reflection

visibleArg : {A : Set} → A → Arg A
visibleArg = arg (arg-info visible (modality relevant quantity-ω))

identity : quoteTerm (λ (x : Nat) → x) ≡ lam visible (abs "x" (var 0 []))
identity = refl

literal : quoteTerm 3 ≡ lit (nat 3)
literal = refl

applied : quoteTerm (suc zero) ≡ con (quote suc) (visibleArg (con (quote zero) []) ∷ [])
applied = refl

defined : quoteTerm (_+_ 1) ≡ def (quote _+_) (visibleArg (lit (nat 1)) ∷ [])
defined = refl
