-- feature: function_types/sorts
-- expect: reject
-- agda-error: Set₁ != Set
module ch03_function_types.ex14_reject_function_type_too_large where

-- Quantifying over `Set` cannot produce a type in `Set`.

polymorphic-id : Set
polymorphic-id = (A : Set) → A → A
