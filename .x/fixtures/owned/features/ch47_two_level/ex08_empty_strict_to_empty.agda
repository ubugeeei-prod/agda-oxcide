{-# OPTIONS --two-level #-}
-- feature: two-level/elimination
-- expect: accept
-- note: The manual calls this feature disputed (Agda issue #5761).
module ch47_two_level.ex08_empty_strict_to_empty where

-- Agda currently accepts a map from the empty outer type to the empty
-- inner type, since the absurd match has no clauses to check.

data ⊥ˢ : SSet where
data ⊥ : Set where

absurdInner : ⊥ˢ → ⊥
absurdInner ()
