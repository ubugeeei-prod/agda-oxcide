-- Pinned Agda 2.8.0 rejects this module with [InstanceNoCandidate].

{-# OPTIONS --safe --without-K #-}

module plain_candidate where

-- A constructor outside an instance block is no candidate.

open import Agda.Builtin.Bool using (Bool; true; false)

data IsTrue : Bool → Set where
  itsTrue : IsTrue true

guarded : (b : Bool) → {{IsTrue b}} → Bool
guarded b = b

checked : Bool
checked = guarded true
