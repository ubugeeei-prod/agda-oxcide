-- feature: sort_system/pisort
-- expect: accept
-- `piSort` gives `Setω` when the codomain's level depends on the bound
-- variable, and `Set (l ⊔ l′)` otherwise.
module ch29_sort_system.ex10_dependent_sorts where

open import Agda.Primitive

dependent : Setω
dependent = (l : Level) → Set l

fixed : Set₁
fixed = (l : Level) → Set

join : (l l′ : Level) → Set (lsuc (l ⊔ l′))
join l l′ = (A : Set l) → Set l′
