{-# OPTIONS --safe --without-K #-}

module static_map where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List)
open import Agda.Builtin.Maybe using (Maybe; nothing; just)
open import Agda.Builtin.Nat using (Nat)

Key : Set
Key = List Nat

data ⊥ : Set where

data Compare (requested stored : Key) : Set where
  same : requested ≡ stored → Compare requested stored
  different : (requested ≡ stored → ⊥) → Compare requested stored

-- A slot can return its payload only after an exact comparison of its key.
verify : ∀ {A : Set} {requested stored} →
  Compare requested stored → A → Maybe A
verify (same equality) value = just value
verify (different inequality) value = nothing

hit-implies-equal : ∀ {A : Set} {requested stored} {value result : A}
  (compared : Compare requested stored) →
  verify compared value ≡ just result → requested ≡ stored
hit-implies-equal (same equality) result = equality
hit-implies-equal (different inequality) ()

hit-preserves-value : ∀ {A : Set} {requested stored} {value result : A}
  (compared : Compare requested stored) →
  verify compared value ≡ just result → value ≡ result
hit-preserves-value (same equality) refl = refl
hit-preserves-value (different inequality) ()

placed-member-is-found : ∀ {A : Set} {key} (compared : Compare key key) (value : A) →
  verify compared value ≡ just value
placed-member-is-found (same equality) value = refl
placed-member-is-found (different inequality) value with inequality refl
... | ()

-- The model describes slot verification. Native tests check that the bounded
-- placement procedure assigns every member a unique slot.
