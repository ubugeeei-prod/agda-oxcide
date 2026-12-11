{-# OPTIONS --safe --without-K #-}

module lsp_io where

open import Agda.Builtin.Bool using (Bool; false; true)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Nat using (Nat; _+_; _==_)

-- The wire count includes the header and the complete body. Validation takes
-- place after the timed exchange and controls whether the sample is retained.
sample : (valid : Bool) → (header body : Nat) → Maybe Nat
sample true header body = just (header + body)
sample false header body = nothing

invalid-cannot-publish : ∀ header body → sample false header body ≡ nothing
invalid-cannot-publish header body = refl

valid-counts-frame : ∀ header body →
  sample true header body ≡ just (header + body)
valid-counts-frame header body = refl

diagnostics : (expected observed : Nat) → (empty : Bool) → Bool
diagnostics expected observed true = expected == observed
diagnostics expected observed false = false

errors-cannot-publish : ∀ expected observed header body →
  sample (diagnostics expected observed false) header body ≡ nothing
errors-cannot-publish expected observed header body = refl
