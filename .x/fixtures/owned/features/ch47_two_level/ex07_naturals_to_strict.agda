{-# OPTIONS --two-level #-}
-- feature: two-level/elimination
-- expect: reject
-- agda-error: Cannot eliminate fibrant type ℕ unless target type is also fibrant
module ch47_two_level.ex07_naturals_to_strict where

-- The other direction would match on an inner type with an outer motive.

open import ch47_two_level.ex06_strict_naturals

toStrict : ℕ → ℕˢ
toStrict zero     = zeroˢ
toStrict (succ n) = succˢ (toStrict n)
