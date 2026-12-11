{-# OPTIONS --safe --without-K #-}

module options where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)

------------------------------------------------------------------------
-- Option compatibility across imports

-- Agda orders a flag false before true. An infective flag that an imported
-- module uses must be used by its importer; a coinfective flag that the
-- importer uses must be used by the imported module.

data _≤_ : Bool → Bool → Set where
  off : ∀ {b} → false ≤ b
  on : true ≤ true

≤-trans : ∀ {a b c} → a ≤ b → b ≤ c → a ≤ c
≤-trans off q = off
≤-trans on on = on

data Kind : Set where
  infective coinfective : Kind

-- Whether a flag permits an import, from the flag in the importing module
-- and in the imported module.
Compatible : Kind → (current imported : Bool) → Set
Compatible infective current imported = imported ≤ current
Compatible coinfective current imported = current ≤ imported

-- The check is local: an import is checked against the module that names
-- it. Compatibility then holds along every chain of imports, so a --safe
-- module cannot reach an unsafe module through a safe one.
chain : ∀ k {a b c} → Compatible k a b → Compatible k b c → Compatible k a c
chain infective p q = ≤-trans q p
chain coinfective p q = ≤-trans p q

safe-chain :
  ∀ {middle bottom} →
  Compatible coinfective true middle →
  Compatible coinfective middle bottom →
  bottom ≡ true
safe-chain on on = refl

-- Agda relaxes --cubical-compatible for modules that keep K and are not
-- --safe: they may import modules that also keep K.
not : Bool → Bool
not true = false
not false = true

_∨_ : Bool → Bool → Bool
true ∨ b = true
false ∨ b = b

cubical-compatible-ok :
  (cubical current-k imported-k safe imported-cubical : Bool) → Bool
cubical-compatible-ok false current-k imported-k safe imported-cubical = true
cubical-compatible-ok true current-k imported-k safe imported-cubical =
  imported-cubical ∨ not (current-k ∨ (imported-k ∨ safe))

-- Under --safe the relaxation is gone: the rule is plain coinfectiveness.
cubical-compatible-safe :
  ∀ current-k imported-k imported-cubical →
  cubical-compatible-ok true current-k imported-k true imported-cubical
    ≡ imported-cubical
cubical-compatible-safe current-k imported-k true = refl
cubical-compatible-safe true imported-k false = refl
cubical-compatible-safe false true false = refl
cubical-compatible-safe false false false = refl

------------------------------------------------------------------------
-- Unsafe settings are refused after every pragma

-- A module's pragmas are applied one at a time, and --safe is checked on the
-- options after each one. A later pragma cannot undo an earlier refusal.

data Outcome : Set where
  accepted refused : Outcome

record Settings : Set where
  constructor settings
  field
    safe unsafe : Bool

open Settings

check : Settings → Outcome
check (settings true true) = refused
check _ = accepted

apply-all : Settings → List (Settings → Settings) → Outcome
apply-all s [] = check s
apply-all s (p ∷ ps) with check (p s)
... | refused = refused
... | accepted = apply-all (p s) ps

refusal-is-final :
  ∀ s p ps → check (p s) ≡ refused → apply-all s (p ∷ ps) ≡ refused
refusal-is-final s p ps eq rewrite eq = refl
