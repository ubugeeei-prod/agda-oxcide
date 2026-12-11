{-# OPTIONS --safe --without-K #-}

module abstracted_fields where

-- A with-clause sees each pattern variable of its parent at the type the
-- abstraction gives it, including a variable bound by a constructor field
-- whose type mentions the abstracted expression. Pinned Agda 2.8.0 accepts
-- this module.

open import Agda.Builtin.Nat
open import Agda.Builtin.Equality

data Maybe (A : Set) : Set where
  nothing : Maybe A
  just : A → Maybe A

data List (A : Set) : Set where
  [] : List A
  _∷_ : A → List A → List A

map : {A B : Set} → (A → B) → List A → List B
map f [] = []
map f (x ∷ xs) = f x ∷ map f xs

data MAll (P : Nat → Set) : Maybe Nat → Set where
  nothing : MAll P nothing
  just : ∀ {x} → P x → MAll P (just x)

data All (Q : Maybe Nat → Set) : List (Maybe Nat) → Set where
  [] : All Q []
  _∷_ : ∀ {x xs} → Q x → All Q xs → All Q (x ∷ xs)

data Eq (A : Set) (a : A) : A → Set where
  rfl : Eq A a a

fresh : (P : Nat → Set) {v : Nat} → MAll P (just v) → P v
fresh P (just p) = p

count : (P : Nat → Set) {v : Nat} → MAll P (just v) → Nat
count P (just p) = 1

-- The field px has type MAll P w, so the inversion on w = just v applies.
inverted : (P : Nat → Set) {f : Nat → Maybe Nat} (xs : List Nat) →
  All (MAll P) (map f xs) → Nat
inverted P [] [] = 0
inverted P {f} (x ∷ xs) (px ∷ pxs) with f x
... | nothing = 0
... | just v with just pv ← px = v

-- Nested with-clauses keep the abstracted type.
nested : (P : Nat → Set) {f : Nat → Maybe Nat} (xs : List Nat) →
  All (MAll P) (map f xs) → Nat → Nat
nested P [] [] n = n
nested P {f} (x ∷ xs) (px ∷ pxs) n with f x
... | nothing = n
... | just v with fresh P px
...   | q with n
...     | zero = v
...     | suc m = m

-- Sibling clauses may rename the parent's variables.
renamed : (P : Nat → Set) {f : Nat → Maybe Nat} (xs : List Nat) →
  All (MAll P) (map f xs) → Nat
renamed P [] [] = 0
renamed P {f} (x ∷ xs) (px ∷ pxs) with f x
renamed P {f} (y ∷ ys) (py ∷ pys) | nothing = 0
renamed P {f} (y ∷ ys) (py ∷ pys) | just v = count P {v} py

-- A rewrite gives the field its rewritten type.
rewritten : (P : Nat → Set) {f : Nat → Maybe Nat} (x v : Nat) →
  f x ≡ just v → All (MAll P) (map f (x ∷ [])) → Nat
rewritten P {f} x v eq (px ∷ pxs) rewrite eq = count P px

-- A variable whose index was forced by a dot pattern is abstracted too.
dotted : (P : Nat → Set) (f : Nat → Maybe Nat) (n : Nat) (m : Maybe Nat) →
  Eq (Maybe Nat) (f n) m → MAll P m → Nat
dotted P f n .(f n) rfl pm with f n
... | nothing = 0
... | just v = count P {v} pm

data Box : Set where
  box : Nat → Box

data BAll (P : Nat → Set) : Box → Set where
  boxed : ∀ {n} → P n → BAll P (box n)

data BoxAll (Q : Box → Set) : List Box → Set where
  [] : BoxAll Q []
  _∷_ : ∀ {x xs} → Q x → BoxAll Q xs → BoxAll Q (x ∷ xs)

counted : (P : Nat → Set) {v : Nat} → BAll P (box v) → Nat
counted P (boxed p) = 1

-- An inline with abstracts the field's type as an ordinary one does.
inline : (P : Nat → Set) {f : Nat → Box} (xs : List Nat) →
  BoxAll (BAll P) (map f xs) → Nat
inline P [] [] = 0
inline P {f} (x ∷ xs) (px ∷ pxs) with box v ← f x = counted P {v} px

inline-twice : (P : Nat → Set) {f : Nat → Box} (xs : List Nat) →
  BoxAll (BAll P) (map f xs) → Nat
inline-twice P [] [] = 0
inline-twice P {f} (x ∷ xs) (px ∷ pxs)
  with box v ← f x with boxed p ← px = v
