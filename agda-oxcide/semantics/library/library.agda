{-# OPTIONS --safe --without-K #-}

module library where

open import Agda.Builtin.Nat using (zero; suc; _+_; _-_; _*_; _==_)
  renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; false; true)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Maybe using (Maybe)

-- The kernel evaluates these builtins directly on literals. The clauses in
-- the embedded modules remain the definition; these laws are consequences the
-- literal fast paths must agree with.
+-∸-cancel : ∀ n m → (n + m) - n ≡ m
+-∸-cancel zero m = refl
+-∸-cancel (suc n) m = +-∸-cancel n m

∸-self : ∀ n → n - n ≡ 0
∸-self zero = refl
∸-self (suc n) = ∸-self n

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

*-zeroˡ : ∀ n → 0 * n ≡ 0
*-zeroˡ n = refl

literal-arithmetic : (2 + 3) * 4 - 5 ≡ 15
literal-arithmetic = refl

-- Machine integers are bounded; a literal result outside that range is
-- refused as a resource limit instead of wrapping.

-- The original lookup remains available when indexed placement exhausts its
-- budget. With an index for the same bindings, either choice gives one answer.
resolve : {Name Source : Set} →
  (Name → Maybe Source) → (Name → Maybe Source) → Bool → Name → Maybe Source
resolve original indexed false name = original name
resolve original indexed true name = indexed name

resolve-same : ∀ {Name Source : Set} (original indexed : Name → Maybe Source)
  available name → indexed name ≡ original name →
  resolve original indexed available name ≡ original name
resolve-same original indexed false name agrees = refl
resolve-same original indexed true name agrees = agrees
