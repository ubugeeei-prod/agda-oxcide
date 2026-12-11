{-# OPTIONS --safe --without-K #-}

module quotation where

open import Agda.Builtin.Nat using (zero; suc; _<_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)

-- quoteTerm eta-contracts lambdas before it reflects a term: λ x → f x is
-- f when f does not use x, and f then loses the binder of x. This file
-- models the contraction on de Bruijn terms, as quotation.ml's [occurs],
-- [lower], and [eta_contract] do, and proves that it gives back the
-- function of an eta-expansion.

data Term : Set where
  var : ℕ → Term
  app : Term → Term → Term
  lam : Term → Term

_∨_ : Bool → Bool → Bool
true ∨ _ = true
false ∨ b = b

if_then_else_ : {A : Set} → Bool → A → A → A
if true then x else _ = x
if false then _ else y = y

_==_ : ℕ → ℕ → Bool
zero == zero = true
zero == suc _ = false
suc _ == zero = false
suc m == suc n = m == n

pred : ℕ → ℕ
pred zero = zero
pred (suc n) = n

-- Whether index d occurs.
occurs : ℕ → Term → Bool
occurs d (var n) = d == n
occurs d (app f a) = occurs d f ∨ occurs d a
occurs d (lam t) = occurs (suc d) t

-- Remove binder d, which does not occur.
lower : ℕ → Term → Term
lower d (var n) = if d < n then var (pred n) else var n
lower d (app f a) = app (lower d f) (lower d a)
lower d (lam t) = lam (lower (suc d) t)

-- Add binder d.
weaken : ℕ → Term → Term
weaken d (var n) = if n < d then var n else var (suc n)
weaken d (app f a) = app (weaken d f) (weaken d a)
weaken d (lam t) = lam (weaken (suc d) t)

-- One contraction at the root, after the body is contracted.
contract : Term → Term
contract (lam (app f (var zero))) =
  if occurs zero f then lam (app f (var zero)) else lower zero f
contract t = t

-- Arithmetic facts about the builtin comparison.
<-irrefl : ∀ n → (n < n) ≡ false
<-irrefl zero = refl
<-irrefl (suc n) = <-irrefl n

<-suc : ∀ d n → (n < d) ≡ false → (d < suc n) ≡ true
<-suc zero n p = refl
<-suc (suc d) zero ()
<-suc (suc d) (suc n) p = <-suc d n p

<-false : ∀ d n → (n < d) ≡ true → (d < n) ≡ false
<-false zero n ()
<-false (suc d) zero p = refl
<-false (suc d) (suc n) p = <-false d n p

==-false : ∀ d n → (n < d) ≡ true → (d == n) ≡ false
==-false zero n ()
==-false (suc d) zero p = refl
==-false (suc d) (suc n) p = ==-false d n p

==-suc : ∀ d n → (n < d) ≡ false → (d == suc n) ≡ false
==-suc zero n p = refl
==-suc (suc d) zero ()
==-suc (suc d) (suc n) p = ==-suc d n p

-- Lowering undoes weakening at the same binder.
lower-weaken : ∀ d t → lower d (weaken d t) ≡ t
lower-weaken d (var n) with n < d in below
... | true rewrite <-false d n below = refl
... | false rewrite <-suc d n below = refl
lower-weaken d (app f a) rewrite lower-weaken d f | lower-weaken d a = refl
lower-weaken d (lam t) rewrite lower-weaken (suc d) t = refl

-- A weakened term does not use the binder that weakening added.
fresh : ∀ d t → occurs d (weaken d t) ≡ false
fresh d (var n) with n < d in below
... | true = ==-false d n below
... | false = ==-suc d n below
fresh d (app f a) rewrite fresh d f | fresh d a = refl
fresh d (lam t) = fresh (suc d) t

-- Contracting the eta-expansion of f gives f back.
contract-eta : ∀ f → contract (lam (app (weaken zero f) (var zero))) ≡ f
contract-eta f rewrite fresh zero f = lower-weaken zero f

-- A lambda whose body uses its variable elsewhere stays.
kept : contract (lam (app (var zero) (var zero))) ≡ lam (app (var zero) (var zero))
kept = refl
