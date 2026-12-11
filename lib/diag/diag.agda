{-# OPTIONS --safe --without-K #-}

module diag where

open import Agda.Builtin.Nat using (Nat)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

data Mode : Set where
  rich compact json : Mode

record Diagnostic : Set where
  constructor diagnostic
  field
    code start length : Nat
    notes : List Nat

-- Presentation is a view: the complete diagnosis remains its source.
record View : Set where
  constructor view
  field
    mode : Mode
    source : Diagnostic

present : Mode → Diagnostic → View
present mode source = view mode source

same-diagnosis : ∀ mode source → View.source (present mode source) ≡ source
same-diagnosis mode source = refl

same-range : ∀ mode source → Diagnostic.start (View.source (present mode source)) ≡ Diagnostic.start source
same-range mode source = refl

data FixAction : Set where
  remove : FixAction
  replace : Nat → List Nat → FixAction

action : List Nat → FixAction
action [] = remove
action (byte ∷ rest) = replace byte rest

empty-removes : action [] ≡ remove
empty-removes = refl

replacement-retains-bytes : ∀ byte rest → action (byte ∷ rest) ≡ replace byte rest
replacement-retains-bytes byte rest = refl

-- This model states preservation of the model and byte origin across views.
-- Native tests cover escaping, ranges, bounds, source ownership, and JSON.
-- Terminal rendering and the handwritten implementation are not refined here.
