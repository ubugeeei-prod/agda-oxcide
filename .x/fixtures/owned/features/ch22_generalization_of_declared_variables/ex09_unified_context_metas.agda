-- feature: generalization_of_declared_variables/unsolved_metavariables
-- expect: accept
-- note: adapted from the Agda user manual (generalization-of-declared-variables), MIT license
module ch22_generalization_of_declared_variables.ex09_unified_context_metas where

-- Each substitution brings two nested context metas, but `_∘_` unifies
-- some of them, so `assoc` generalizes over only four contexts.

open import Agda.Builtin.Equality

postulate
  Con : Set

variable
  Γ Δ Θ : Con

postulate
  Sub : Con → Con → Set

  idS : Sub Γ Γ
  _∘_ : Sub Γ Δ → Sub Δ Θ → Sub Γ Θ

variable
  δ σ γ : Sub Γ Δ

postulate
  assoc : δ ∘ (σ ∘ γ) ≡ (δ ∘ σ) ∘ γ

-- The surviving names are δ.Γ, δ.Δ, σ.Δ, and γ.Δ; any composable triple fits.
named : ∀ {a b c d} (f : Sub a b) (g : Sub b c) (h : Sub c d) → f ∘ (g ∘ h) ≡ (f ∘ g) ∘ h
named f g h = assoc
