-- Pinned Agda 2.8.0 rejects this module with [UnsolvedMetaVariables].

module zero_input_guess where

-- rank i ≡ 0 holds for both inhabitants of V true and V false, so the
-- implicit i is not determined. rank has two clauses with the same head,
-- so upstream does not invert it, and it does not enumerate inputs.

open import Agda.Builtin.Nat using (Nat; zero)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)

data V : Bool → Set where
  a : V true
  b : V false

rank : ∀ {x} → V x → Nat
rank a = zero
rank b = zero

ok : ({i : V true} → rank i ≡ 0 → Set) → Set
ok prove = prove refl
