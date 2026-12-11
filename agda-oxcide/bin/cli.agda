{-# OPTIONS --safe --without-K #-}

module cli where

open import Agda.Builtin.Nat using (Nat)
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

-- A CLIF response reaches stdout only after a successful complete check and
-- a successful native dump of the local entry.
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

publish-clif : Check → Entry → Native → Publication
publish-clif checked local (rendered bytes) = written bytes
publish-clif _ _ _ = withheld

reject-withholds : (entry : Entry) (result : Native) →
  publish-clif rejected entry result ≡ withheld
reject-withholds entry result = refl

missing-withholds : (result : Native) →
  publish-clif checked missing result ≡ withheld
missing-withholds result = refl

limit-withholds : publish-clif checked local limited ≡ withheld
limit-withholds = refl

complete-publishes : (bytes : Nat) →
  publish-clif checked local (rendered bytes) ≡ written bytes
complete-publishes bytes = refl
