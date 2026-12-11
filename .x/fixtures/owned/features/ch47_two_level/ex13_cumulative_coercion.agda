{-# OPTIONS --two-level --cumulativity #-}
-- feature: two-level/cumulativity
-- expect: accept
-- note: adapted from the Agda user manual (two-level), MIT license
module ch47_two_level.ex13_cumulative_coercion where

-- With --cumulativity, each `Set a` is a subtype of `SSet a`, so the
-- coercion into the outer level is the identity.

c′ : Set → SSet
c′ A = A
