-- feature: sort_system/pisort
-- expect: reject
-- agda-error: Setω != Set₁
-- When the level depends on the bound variable, no finite `Set` fits.
module ch29_sort_system.ex11_dependent_sort_too_small where

open import Agda.Primitive

dependent : Set₁
dependent = (l : Level) → Set l
