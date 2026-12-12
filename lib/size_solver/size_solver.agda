{-# OPTIONS --safe --without-K #-}

module size_solver where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; nothing; just)

------------------------------------------------------------------------
-- Comparisons on edges

-- An edge X --(R, n)--> Y of the constraint graph says X R Y + n. The
-- comparison part of following two edges is the stronger of the two.
data Cmp : Set where
  lt le : Cmp

_∘_ : Cmp → Cmp → Cmp
lt ∘ _ = lt
le ∘ c = c

∘-identityˡ : ∀ c → le ∘ c ≡ c
∘-identityˡ c = refl

∘-identityʳ : ∀ c → c ∘ le ≡ c
∘-identityʳ lt = refl
∘-identityʳ le = refl

∘-assoc : ∀ a b c → (a ∘ b) ∘ c ≡ a ∘ (b ∘ c)
∘-assoc lt b c = refl
∘-assoc le b c = refl

∘-comm : ∀ a b → a ∘ b ≡ b ∘ a
∘-comm lt lt = refl
∘-comm lt le = refl
∘-comm le lt = refl
∘-comm le le = refl

------------------------------------------------------------------------
-- Weights

-- A strict edge of offset n + 1 carries the same bound as a non-strict
-- edge of offset n: X < Y + n + 1 holds exactly when X ≤ Y + n. The solver
-- compares labels by this weight, so the two forms are interchangeable.
weight : Cmp → ℕ → ℕ
weight lt (suc n) = n
weight lt zero = zero
weight le n = n

strict-is-predecessor : ∀ n → weight lt (suc n) ≡ weight le n
strict-is-predecessor n = refl

------------------------------------------------------------------------
-- Collecting simplified constraints

infixr 5 _++_

_++_ : {A : Set} → List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

rev-append : {A : Set} → List A → List A → List A
rev-append [] ys = ys
rev-append (x ∷ xs) ys = rev-append xs (x ∷ ys)

rev-append-suffix : {A : Set} (xs ys zs : List A) →
  rev-append xs (ys ++ zs) ≡ rev-append xs ys ++ zs
rev-append-suffix [] ys zs = refl
rev-append-suffix (x ∷ xs) ys zs = rev-append-suffix xs (x ∷ ys) zs

undo-rev-append : {A : Set} (xs ys : List A) →
  rev-append (rev-append xs ys) [] ≡ rev-append ys xs
undo-rev-append [] ys = refl
undo-rev-append (x ∷ xs) ys = undo-rev-append xs (x ∷ ys)

-- A batch is one comparison's simplification result. `nothing` means
-- an inconsistency, and `just []` means the comparison was trivial.
collect-forward : {A : Set} → List (Maybe (List A)) → List A → Maybe (List A)
collect-forward [] acc = just acc
collect-forward (nothing ∷ _) acc = nothing
collect-forward (just batch ∷ rest) acc = collect-forward rest (acc ++ batch)

collect-reversed : {A : Set} → List (Maybe (List A)) → List A → Maybe (List A)
collect-reversed [] acc = just (rev-append acc [])
collect-reversed (nothing ∷ _) acc = nothing
collect-reversed (just batch ∷ rest) acc =
  collect-reversed rest (rev-append batch acc)

cong : {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl

trans : {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q

collect-invariant : {A : Set} (batches : List (Maybe (List A))) (acc : List A) →
  collect-reversed batches acc ≡ collect-forward batches (rev-append acc [])
collect-invariant [] acc = refl
collect-invariant (nothing ∷ rest) acc = refl
collect-invariant (just batch ∷ rest) acc =
  trans (collect-invariant rest (rev-append batch acc))
    (cong (collect-forward rest)
      (trans (undo-rev-append batch acc) (rev-append-suffix acc [] batch)))

collect-equivalent : {A : Set} (batches : List (Maybe (List A))) →
  collect-reversed batches [] ≡ collect-forward batches []
collect-equivalent batches = collect-invariant batches []
