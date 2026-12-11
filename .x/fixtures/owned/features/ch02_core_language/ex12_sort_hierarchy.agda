-- feature: core_language/grammar
-- expect: accept
module ch02_core_language.ex12_sort_hierarchy where

-- Sorts form a hierarchy Set₀ : Set₁ : Set₂ … ; Setω sits above every
-- finite level.

open import Agda.Primitive

small : Set₁
small = Set

large : Set₂
large = Set₁

polymorphic : Setω
polymorphic = (ℓ : Level) → Set ℓ
