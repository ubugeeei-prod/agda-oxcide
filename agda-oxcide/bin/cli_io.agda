{-# OPTIONS --safe --without-K #-}

module cli_io where

open import Agda.Builtin.Nat using (Nat)
open import Agda.Builtin.Equality using (_≡_; refl)

data Input : Set where
  stdin file imported : Input

-- Abstract source bytes by a natural. A missing import can be a normal
-- response; required files and standard input return data or a read error.
data Reply : Input → Set where
  source : ∀ {input} → Nat → Reply input
  absent : Reply imported
  limited io-error : ∀ {input} → Reply input

data Presence : Set where
  present missing failed : Presence

presence : ∀ {input} → Reply input → Presence
presence (source _) = present
presence absent = missing
presence limited = failed
presence io-error = failed

missing-import : ∀ {input} (reply : Reply input) →
  presence reply ≡ missing → input ≡ imported
missing-import (source _) ()
missing-import absent refl = refl
missing-import limited ()
missing-import io-error ()

-- This characterizes the abstract read replies. Native effects, channels,
-- and one-shot resumption are exercised by the executable tests.
