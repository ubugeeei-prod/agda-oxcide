{-# OPTIONS --safe --without-K #-}

module manifest where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A manifest path is split at '/'. Only named components are accepted.
data Component : Set where
  empty current parent git named : Component

allowed : Component → Bool
allowed named = true
allowed empty = false
allowed current = false
allowed parent = false
allowed git = false

relative : List Component → Bool
relative [] = true
relative (component ∷ components) with allowed component
... | true = relative components
... | false = false

data _∈_ : Component → List Component → Set where
  here : ∀ {component components} → component ∈ (component ∷ components)
  there : ∀ {component other components} →
    component ∈ components → component ∈ (other ∷ components)

-- No accepted path leaves the fixture checkout or enters Git's metadata.
no-parent : ∀ {components} → parent ∈ components → relative components ≡ false
no-parent here = refl
no-parent {other ∷ components} (there inside) with allowed other
... | true = no-parent inside
... | false = refl

no-git : ∀ {components} → git ∈ components → relative components ≡ false
no-git here = refl
no-git {other ∷ components} (there inside) with allowed other
... | true = no-git inside
... | false = refl

-- The native corpus uses its own include directories when the manifest names
-- them, and the upstream oracle's include directories otherwise.
coverage-includes : {A : Set} → Maybe (List A) → List A → List A
coverage-includes (just coverage) includes = coverage
coverage-includes nothing includes = includes

override : ∀ {A : Set} (coverage includes : List A) →
  coverage-includes (just coverage) includes ≡ coverage
override coverage includes = refl

fallback : ∀ {A : Set} (includes : List A) →
  coverage-includes nothing includes ≡ includes
fallback includes = refl
