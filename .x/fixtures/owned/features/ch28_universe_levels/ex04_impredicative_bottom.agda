-- feature: universe_levels/hierarchy
-- expect: reject
-- agda-error: Set₁ != Set
-- Quantifying over all of `Set` lands in `Set₁`, so the impredicative
-- encoding of ⊥ is not a small type.
module ch28_universe_levels.ex04_impredicative_bottom where

⊥′ : Set
⊥′ = (A : Set) → A
