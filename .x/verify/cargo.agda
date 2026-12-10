{-# OPTIONS --safe --without-K #-}

module cargo where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)

-- Review, inventory, and retention are independent obligations.
accepted : Bool → Bool → Bool → Bool
accepted false inventoried retained = false
accepted true false retained = false
accepted true true retained = retained

review-required : ∀ inventoried retained → accepted false inventoried retained ≡ false
review-required inventoried retained = refl

inventory-required : ∀ retained → accepted true false retained ≡ false
inventory-required retained = refl

retention-required : accepted true true false ≡ false
retention-required = refl

complete : accepted true true true ≡ true
complete = refl

-- The native tests cover metadata, exact direct pins, the inventory, source
-- license text, additional Unicode grants, and missing-file failures. The
-- model does not prove SPDX interpretation, provenance, filesystem behavior,
-- or artifact-specific redistribution compliance.
