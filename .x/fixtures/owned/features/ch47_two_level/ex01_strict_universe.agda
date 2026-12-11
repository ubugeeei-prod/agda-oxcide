{-# OPTIONS --two-level --without-K #-}
-- feature: two-level/sset
-- expect: accept
-- note: adapted from the Agda user manual (two-level), MIT license
module ch47_two_level.ex01_strict_universe where

-- --two-level adds a second hierarchy of strict universes, `SSet`. Any
-- inner type has an outer copy, built here as a one-field record.

record Outer (A : Set) : SSet where
  constructor ↑
  field
    ↓ : A

open Outer public
