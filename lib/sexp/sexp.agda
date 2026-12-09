{-# OPTIONS --safe --without-K #-}

module sexp where

open import Agda.Builtin.Nat using () renaming (Nat to ℕ)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- The reader is a loop over tokens with an explicit stack: one frame of
-- children read so far, in reverse, for every group that is still open. This
-- file proves that the loop reads back exactly what was written.

data Token : Set where
  ⟨ ⟩ : Token
  atom : ℕ → Token

data Value : Set where
  leaf : ℕ → Value
  node : List Value → Value

infixr 5 _++_

_++_ : ∀ {A : Set} → List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

-- Reverse xs onto ys.
infixr 5 _ʳ++_

_ʳ++_ : ∀ {A : Set} → List A → List A → List A
[] ʳ++ ys = ys
(x ∷ xs) ʳ++ ys = xs ʳ++ (x ∷ ys)

reverse : ∀ {A : Set} → List A → List A
reverse xs = xs ʳ++ []

------------------------------------------------------------------------
-- Writing and reading

mutual
  write : Value → List Token
  write (leaf n) = atom n ∷ []
  write (node vs) = ⟨ ∷ (writes vs ++ (⟩ ∷ []))

  writes : List Value → List Token
  writes [] = []
  writes (v ∷ vs) = write v ++ writes vs

-- The loop. It recurses on the tokens only: the depth of the input is the
-- length of the stack, never the depth of the recursion.
run : (stack : List (List Value)) (current : List Value) → List Token →
      Maybe (List Value)
run stack current (atom n ∷ ts) = run stack (leaf n ∷ current) ts
run stack current (⟨ ∷ ts) = run (current ∷ stack) [] ts
run [] current (⟩ ∷ ts) = nothing
run (outer ∷ stack) current (⟩ ∷ ts) = run stack (node (reverse current) ∷ outer) ts
run [] current [] = just (reverse current)
run (outer ∷ stack) current [] = nothing

read : List Token → Maybe (List Value)
read = run [] []

------------------------------------------------------------------------
-- Lists

++-assoc : ∀ {A : Set} (xs ys zs : List A) → (xs ++ ys) ++ zs ≡ xs ++ (ys ++ zs)
++-assoc [] ys zs = refl
++-assoc (x ∷ xs) ys zs rewrite ++-assoc xs ys zs = refl

++-identityʳ : ∀ {A : Set} (xs : List A) → xs ++ [] ≡ xs
++-identityʳ [] = refl
++-identityʳ (x ∷ xs) rewrite ++-identityʳ xs = refl

ʳ++-ʳ++ : ∀ {A : Set} (xs ys zs : List A) → (xs ʳ++ ys) ʳ++ zs ≡ ys ʳ++ (xs ++ zs)
ʳ++-ʳ++ [] ys zs = refl
ʳ++-ʳ++ (x ∷ xs) ys zs = ʳ++-ʳ++ xs (x ∷ ys) zs

reverse-involutive : ∀ {A : Set} (xs : List A) → reverse (reverse xs) ≡ xs
reverse-involutive xs rewrite ʳ++-ʳ++ xs [] [] = ++-identityʳ xs

------------------------------------------------------------------------
-- Reading what was written

-- Reading the tokens of a value, in any state and before any further input,
-- pushes exactly that value; reading those of a sequence pushes its values
-- in order.
mutual
  run-write : ∀ v stack current ts →
    run stack current (write v ++ ts) ≡ run stack (v ∷ current) ts
  run-write (leaf n) stack current ts = refl
  run-write (node vs) stack current ts
    rewrite ++-assoc (writes vs) (⟩ ∷ []) ts
          | run-writes vs (current ∷ stack) [] (⟩ ∷ ts)
          | reverse-involutive vs = refl

  run-writes : ∀ vs stack current ts →
    run stack current (writes vs ++ ts) ≡ run stack (vs ʳ++ current) ts
  run-writes [] stack current ts = refl
  run-writes (v ∷ vs) stack current ts
    rewrite ++-assoc (write v) (writes vs) ts
          | run-write v stack current (writes vs ++ ts)
          | run-writes vs stack (v ∷ current) ts = refl

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q

cong : ∀ {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl

-- The same with no input to follow.
run-writes-end : ∀ vs stack current →
  run stack current (writes vs) ≡ run stack (vs ʳ++ current) []
run-writes-end vs stack current =
  trans (cong (run stack current) (sym (++-identityʳ (writes vs))))
        (run-writes vs stack current [])

-- The round trip: a written sequence of values is read back unchanged.
read-writes : ∀ vs → read (writes vs) ≡ just vs
read-writes vs =
  trans (run-writes-end vs [] []) (cong just (reverse-involutive vs))

-- In particular one value is read back as that value alone.
read-write : ∀ v → read (write v) ≡ just (v ∷ [])
read-write v =
  trans (cong read (sym (++-identityʳ (write v)))) (run-write v [] [] [])

------------------------------------------------------------------------
-- Rejecting what was not written

-- A closing parenthesis with no open group is refused, whatever follows.
unexpected-close : ∀ current ts → run [] current (⟩ ∷ ts) ≡ nothing
unexpected-close current ts = refl

-- A group that is never closed is refused, however well-formed its contents.
unclosed : ∀ vs → read (⟨ ∷ writes vs) ≡ nothing
unclosed vs = run-writes-end vs ([] ∷ []) []

-- So is one closed once too often.
overclosed : ∀ vs ts → read (writes vs ++ (⟩ ∷ ts)) ≡ nothing
overclosed vs ts = run-writes vs [] [] (⟩ ∷ ts)

-- Tokens are taken as given: splitting text into atoms, quoted atoms, and
-- comments, and the bounds on depth and size, are covered by the executable
-- cases. The model's stack is unbounded.
