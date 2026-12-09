{-# OPTIONS --safe --without-K #-}

module elab where

open import Agda.Builtin.Nat using (zero; suc; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A session keeps the status of every module it has met. A module is checked
-- at most once, and a module that imports itself, directly or through
-- others, is an error.

data Status : Set where
  unseen checking checked : Status

-- What a request for a module does: start checking it, refuse a cycle, or
-- reuse the earlier result.
data Action : Set where
  start cycle reuse : Action

request : Status → Action
request unseen = start
request checking = cycle
request checked = reuse

-- The status after the action completes.
after : Status → Maybe Status
after unseen = just checked
after checking = nothing
after checked = just checked

-- A module that is being checked cannot be requested again.
cycle-refused : after checking ≡ nothing
cycle-refused = refl

-- A finished module is reused: a second request changes nothing.
reuse-stable : ∀ s t → after s ≡ just t → after t ≡ just t
reuse-stable unseen .checked refl = refl
reuse-stable checked .checked refl = refl

-- Only an unseen module is ever checked.
start-only-unseen : ∀ s → request s ≡ start → s ≡ unseen
start-only-unseen unseen p = refl

-- The table of modules, keyed by name.
Table : Set
Table = ℕ → Status

_[_↦_] : Table → ℕ → Status → Table
(τ [ k ↦ s ]) n with n == k
... | true = s
... | false = τ n

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

-- Marking a module records its status …
marked : ∀ τ k s → (τ [ k ↦ s ]) k ≡ s
marked τ k s rewrite ==-refl k = refl

-- … and leaves every other module as it was: checking an import never
-- forgets or invents the result of another module.
others : ∀ τ k s n → (n == k) ≡ false → (τ [ k ↦ s ]) n ≡ τ n
others τ k s n n≢k rewrite n≢k = refl

-- While a module is being checked it is marked, so a request from one of its
-- own imports is a cycle.
self-import : ∀ τ k → request ((τ [ k ↦ checking ]) k) ≡ cycle
self-import τ k rewrite marked τ k checking = refl

-- Elaboration itself is specified by the modules beside this one; this file
-- covers the session's module table.
