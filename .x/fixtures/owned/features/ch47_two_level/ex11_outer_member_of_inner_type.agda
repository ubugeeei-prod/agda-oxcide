{-# OPTIONS --two-level #-}
-- feature: two-level/datatypes
-- expect: reject
-- agda-error: (Reason: SSet is not less or equal than Set)
module ch47_two_level.ex11_outer_member_of_inner_type where

-- A record may live in `Set` only if all its fields do.

open import ch47_two_level.ex06_strict_naturals

record Wrapped : Set where
  field
    value : ℕˢ
