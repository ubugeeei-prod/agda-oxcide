-- Pinned Agda 2.8.0 rejects this module with [InstanceNoCandidate].

{-# OPTIONS --safe --without-K #-}

module missing_candidate where

-- Only the constructor in the instance block is a candidate, and it does
-- not build [IsTrue false].

open import Agda.Builtin.Bool using (Bool; true; false)

data IsTrue : Bool → Set where
  instance
    itsTrue : IsTrue true

guarded : (b : Bool) → {{IsTrue b}} → Bool
guarded b = b

unchecked : Bool
unchecked = guarded false
