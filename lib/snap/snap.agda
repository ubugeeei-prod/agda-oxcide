{-# OPTIONS --safe --without-K #-}

module snap where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List)
open import Agda.Builtin.Maybe using (Maybe; nothing; just)
open import Agda.Builtin.Nat using (Nat)

Bytes : Set
Bytes = List Nat

Baseline : Set
Baseline = Maybe Bytes

record Proposal : Set where
  constructor stage
  field
    before : Baseline
    after : Bytes

-- Checking may stage a proposal, and it retains the original baseline.
check : (update equal : Bool) → Baseline → Bytes → Maybe Proposal
check update true baseline actual = nothing
check false false baseline actual = nothing
check true false baseline actual = just (stage baseline actual)

matching-does-not-stage : ∀ update baseline actual →
  check update true baseline actual ≡ nothing
matching-does-not-stage update baseline actual = refl

read-only-does-not-stage : ∀ baseline actual →
  check false false baseline actual ≡ nothing
read-only-does-not-stage baseline actual = refl

staged-baseline : ∀ baseline actual →
  check true false baseline actual ≡ just (stage baseline actual)
staged-baseline baseline actual = refl

-- A successful transition requires the saved baseline. Missing and empty
-- baselines are represented by distinct constructors of Maybe.
data Publish (proposal : Proposal) : Baseline → Baseline → Set where
  accept : Publish proposal (Proposal.before proposal) (just (Proposal.after proposal))

publish-baseline : ∀ {proposal current next} →
  Publish proposal current next → current ≡ Proposal.before proposal
publish-baseline accept = refl

publish-bytes : ∀ {proposal current next} →
  Publish proposal current next → next ≡ just (Proposal.after proposal)
publish-bytes accept = refl

-- This model specifies the transitions. Native tests cover the representation,
-- file system operations, and byte-for-byte comparison.
