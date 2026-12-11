{-# OPTIONS --safe --without-K #-}

module upstream_flags where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)

data Flag : Set where
  safe double-check no-double-check : Flag

record Options : Set where
  constructor options
  field
    safe-mode : Bool
    check-again : Bool

defaults : Options
defaults = options false true

assign : Options → Flag → Options
assign (options _ checking) safe = options true checking
assign (options safety _) double-check = options safety true
assign (options safety _) no-double-check = options safety false

apply : Options → List Flag → Options
apply current [] = current
apply current (flag ∷ rest) = apply (assign current flag) rest

safe-stays-enabled : ∀ checking flags →
  Options.safe-mode (apply (options true checking) flags) ≡ true
safe-stays-enabled checking [] = refl
safe-stays-enabled checking (safe ∷ rest) = safe-stays-enabled checking rest
safe-stays-enabled checking (double-check ∷ rest) = safe-stays-enabled true rest
safe-stays-enabled checking (no-double-check ∷ rest) = safe-stays-enabled false rest

native : Options → List Flag
native (options true _) = safe ∷ []
native (options false _) = []

upstream : Options → List Flag
upstream settings@(options _ true) = double-check ∷ native settings
upstream settings@(options _ false) = no-double-check ∷ native settings

tail : List Flag → List Flag
tail [] = []
tail (_ ∷ rest) = rest

shared-safety : ∀ settings → tail (upstream settings) ≡ native settings
shared-safety (options _ true) = refl
shared-safety (options _ false) = refl

opt-out : upstream (apply defaults (no-double-check ∷ [])) ≡ no-double-check ∷ []
opt-out = refl

-- This model describes the option fold and the emitted arguments.
