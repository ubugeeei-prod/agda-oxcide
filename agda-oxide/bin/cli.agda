{-# OPTIONS --safe --without-K #-}

module cli where

open import Agda.Builtin.Bool using (Bool; false; true)
open import Agda.Builtin.Nat using (Nat; zero; suc)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A candidate on the import search path can be absent, loaded, or refused.
-- The first candidate that exists owns the result, including read failures.
data Candidate : Set where
  absent limited io-error : Candidate
  loaded : Nat → Candidate

resolve : List Candidate → Candidate
resolve [] = absent
resolve (absent ∷ rest) = resolve rest
resolve (limited ∷ rest) = limited
resolve (io-error ∷ rest) = io-error
resolve (loaded source ∷ rest) = loaded source

miss-skips : ∀ rest → resolve (absent ∷ rest) ≡ resolve rest
miss-skips rest = refl

limit-stops : ∀ rest → resolve (limited ∷ rest) ≡ limited
limit-stops rest = refl

io-stops : ∀ rest → resolve (io-error ∷ rest) ≡ io-error
io-stops rest = refl

hit-stops : ∀ source rest → resolve (loaded source ∷ rest) ≡ loaded source
hit-stops source rest = refl

-- The model takes the candidate results as input. The executable tests
-- exercise path resolution, read limits, and status and output ordering.

-- A native response reaches stdout only after the complete source checks and
-- the selected operation succeeds on the local entry.
data Check : Set where
  rejected checked : Check

data Entry : Set where
  missing local : Entry

data Native : Set where
  refused limited failed : Native
  rendered : Nat → Native

data Publication : Set where
  withheld : Publication
  written : Nat → Publication

publish-native : Check → Entry → Native → Publication
publish-native checked local (rendered bytes) = written bytes
publish-native _ _ _ = withheld

reject-withholds : (entry : Entry) (result : Native) →
  publish-native rejected entry result ≡ withheld
reject-withholds entry result = refl

missing-withholds : (result : Native) →
  publish-native checked missing result ≡ withheld
missing-withholds result = refl

limit-withholds : publish-native checked local limited ≡ withheld
limit-withholds = refl

complete-publishes : (bytes : Nat) →
  publish-native checked local (rendered bytes) ≡ written bytes
complete-publishes bytes = refl

fits : Nat → Nat → Bool
fits capacity zero = true
fits zero (suc bytes) = false
fits (suc capacity) (suc bytes) = fits capacity bytes

object-result : Nat → Nat → Native
object-result capacity bytes with fits capacity bytes
... | true = rendered bytes
... | false = limited

fits-capacity : (bytes : Nat) → fits bytes bytes ≡ true
fits-capacity zero = refl
fits-capacity (suc bytes) = fits-capacity bytes

exceeds-capacity : (bytes : Nat) → fits bytes (suc bytes) ≡ false
exceeds-capacity zero = refl
exceeds-capacity (suc bytes) = exceeds-capacity bytes

object-at-limit : (bytes : Nat) →
  publish-native checked local (object-result bytes bytes) ≡ written bytes
object-at-limit bytes rewrite fits-capacity bytes = refl

object-over-limit : (bytes : Nat) →
  publish-native checked local (object-result bytes (suc bytes)) ≡ withheld
object-over-limit bytes rewrite exceeds-capacity bytes = refl

data Value : Set where
  boolean : Bool → Value
  natural : Nat → Value

data Execution : Set where
  unsupported exhausted broken : Execution
  complete : Value → Execution

status : Execution → Nat
status unsupported = 1
status exhausted = 3
status broken = 70
status (complete value) = 0

false-succeeds : status (complete (boolean false)) ≡ 0
false-succeeds = refl

true-succeeds : status (complete (boolean true)) ≡ 0
true-succeeds = refl

natural-succeeds : (n : Nat) → status (complete (natural n)) ≡ 0
natural-succeeds n = refl
