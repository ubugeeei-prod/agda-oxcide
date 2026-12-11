{-# OPTIONS --safe --sized-types #-}
-- feature: sized-types/option
-- expect: reject
-- agda-error: The --safe mode does not allow OPTIONS pragma
module ch43_sized_types.ex16_sized_types_unsafe where

-- Agda's sized types admit `∞ < ∞`, which is known to be inconsistent,
-- so --safe refuses the --sized-types option.
