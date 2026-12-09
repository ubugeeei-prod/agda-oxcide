{-# OPTIONS --safe --without-K #-}

module exec where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Nat using (Nat)

data Status : Set where
  exited signaled : Nat → Status
  timed-out : Status

record Capture : Set where
  constructor capture
  field
    status : Status
    stdout stderr : List Nat

-- Capture preserves the observed child status. OS execution, clock behavior,
-- byte limits, and resource cleanup are covered by native tests, not refinement.
status-preserved : (s : Status) (out err : List Nat) →
  Capture.status (capture s out err) ≡ s
status-preserved s out err = refl
