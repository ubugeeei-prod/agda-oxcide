{-# OPTIONS --safe --without-K #-}

module bench where

open import Agda.Builtin.Nat using (zero; suc; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

------------------------------------------------------------------------
-- Exit codes

-- A run succeeds, is refused for its arguments, or fails while measuring.
data Outcome : Set where
  done refused failed : Outcome

exit-code : Outcome → ℕ
exit-code done = 0
exit-code failed = 1
exit-code refused = 2

-- A caller can tell the three apart from the code alone.
exit-code-injective : ∀ a b → exit-code a ≡ exit-code b → a ≡ b
exit-code-injective done done p = refl
exit-code-injective failed failed p = refl
exit-code-injective refused refused p = refl
exit-code-injective done failed ()
exit-code-injective done refused ()
exit-code-injective failed done ()
exit-code-injective failed refused ()
exit-code-injective refused done ()
exit-code-injective refused failed ()

------------------------------------------------------------------------
-- Iterations are never zero

data Positive : ℕ → Set where
  positive : ∀ {n} → Positive (suc n)

-- An explicit count must be positive, or the option is refused.
option : ℕ → Maybe ℕ
option zero = nothing
option (suc n) = just (suc n)

option-positive : ∀ n m → option n ≡ just m → Positive m
option-positive (suc n) .(suc n) refl = positive

-- An accepted option is the count that was written.
option-exact : ∀ n m → option n ≡ just m → m ≡ n
option-exact (suc n) .(suc n) refl = refl

-- The count used is the explicit one, or the suite's default.
resolve : Maybe ℕ → ℕ → ℕ
resolve (just n) default = n
resolve nothing default = default

-- Per-operation figures divide by this count, so it must not be zero.
resolve-positive : ∀ n default → Positive default →
  ∀ chosen → option n ≡ just chosen → Positive (resolve (just chosen) default)
resolve-positive n default d chosen p = option-positive n chosen p

default-positive : ∀ default → Positive default → Positive (resolve nothing default)
default-positive default d = d

------------------------------------------------------------------------
-- Selecting workloads

infix 4 _∈ᵇ_

_∈ᵇ_ : ℕ → List ℕ → Bool
x ∈ᵇ [] = false
x ∈ᵇ (y ∷ ys) with x == y
... | true = true
... | false = x ∈ᵇ ys

known : Bool → ℕ → Maybe (List ℕ)
known true name = just (name ∷ [])
known false name = nothing

-- No name selects every workload; a name selects that workload alone.
select : Maybe ℕ → List ℕ → Maybe (List ℕ)
select nothing all = just all
select (just name) all = known (name ∈ᵇ all) name

-- An unknown name is refused: it never silently selects everything or
-- nothing.
select-unknown : ∀ name all → (name ∈ᵇ all) ≡ false → select (just name) all ≡ nothing
select-unknown name all unknown rewrite unknown = refl

select-known : ∀ name all chosen → select (just name) all ≡ just chosen →
  chosen ≡ name ∷ []
select-known name all chosen p with name ∈ᵇ all
select-known name all .(name ∷ []) refl | true = refl
select-known name all chosen () | false

-- Parsing of the option syntax itself is covered by the executable cases.
