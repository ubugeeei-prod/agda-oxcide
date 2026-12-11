-- feature: sort_system/setomega
-- expect: accept
-- `Setωᵢ : Setωᵢ₊₁`, with ASCII spellings `Setω1`, and data types may be
-- declared in `Setω`.
module ch29_sort_system.ex04_setomega_sorts where

open import Agda.Primitive

ω₀ : Setω1
ω₀ = Setω

ω₁ : Setω₂
ω₁ = Setω1

data Lifted : Setω where
  lift : (ℓ : Level) → Set ℓ → Lifted
