-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

{-# OPTIONS --safe #-}

module absent_member where

-- An omitted hidden irrelevant record field needs evidence too.

data ⊥ : Set where

record R : Set where
  field
    .{p} : ⊥

r : R
r = record {}
