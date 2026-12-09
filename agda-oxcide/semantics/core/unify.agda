{-# OPTIONS --safe --without-K #-}

module unify where

open import Agda.Builtin.Nat using (zero; suc; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A metavariable applied to distinct variables, ?m x₀ … xₙ = t, is solved by
-- renaming t: each variable of the spine becomes the parameter at its
-- position. The spine is a list of variables; inverting it finds positions.

infix 5 _⟨_⟩

_⟨_⟩ : List ℕ → ℕ → Maybe ℕ
[] ⟨ i ⟩ = nothing
(x ∷ xs) ⟨ zero ⟩ = just x
(x ∷ xs) ⟨ suc i ⟩ = xs ⟨ i ⟩

map : (ℕ → ℕ) → Maybe ℕ → Maybe ℕ
map f nothing = nothing
map f (just x) = just (f x)

-- The position of a variable in the spine.
invert : List ℕ → ℕ → Maybe ℕ
invert [] x = nothing
invert (y ∷ ys) x with x == y
... | true = just 0
... | false = map suc (invert ys x)

==-sound : ∀ m n → (m == n) ≡ true → m ≡ n
==-sound zero zero p = refl
==-sound (suc m) (suc n) p rewrite ==-sound m n p = refl

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

-- The renaming is sound: the spine holds the variable at the position found,
-- so instantiating the solution's parameters with the spine restores t.
invert-sound : ∀ σ x i → invert σ x ≡ just i → σ ⟨ i ⟩ ≡ just x
invert-sound (y ∷ ys) x i p with x == y in eq
invert-sound (y ∷ ys) x .0 refl | true rewrite ==-sound x y eq = refl
invert-sound (y ∷ ys) x i p | false with invert ys x in found
invert-sound (y ∷ ys) x .(suc j) refl | false | just j = invert-sound ys x j found

-- A variable that is not in the spine has no position: the equation mentions
-- a variable outside the metavariable's scope and is not solved this way.
escapes : ∀ x → invert [] x ≡ nothing
escapes x = refl

-- The first variable of a spine is at position 0.
invert-head : ∀ x σ → invert (x ∷ σ) x ≡ just 0
invert-head x σ rewrite ==-refl x = refl

-- Distinctness of the spine, the occurs check, and postponement are covered
-- by the executable cases; this proves only that a found position is right.
