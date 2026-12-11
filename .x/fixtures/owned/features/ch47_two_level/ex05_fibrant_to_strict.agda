{-# OPTIONS --two-level --without-K #-}
-- feature: two-level/elimination
-- expect: reject
-- agda-error: Cannot eliminate fibrant type x ≡ y
module ch47_two_level.ex05_fibrant_to_strict where

-- An inner datatype cannot be matched on when the motive lies in `SSet`,
-- so the converse map is rejected.

open import ch47_two_level.ex01_strict_universe
open import ch47_two_level.ex02_strict_equalities

innerToStrict : {A : Set} {x y : A} → x ≡ y → ↑ x ≡ˢ ↑ y
innerToStrict refl = reflˢ
