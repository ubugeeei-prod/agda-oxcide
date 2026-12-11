-- feature: sort_system/setomega
-- expect: reject
-- agda-error: [TooManyArgumentsToSort]
-- The `Setωᵢ` hierarchy has no universe polymorphism; `Setω i` is not a
-- sort.
module ch29_sort_system.ex05_setomega_not_polymorphic where

open import Agda.Primitive

idω : ∀ {i} (A : Setω i) → A → A
idω A x = x
