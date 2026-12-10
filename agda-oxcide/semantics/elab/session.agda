{-# OPTIONS --safe --without-K #-}

module session where

open import Agda.Builtin.Nat using (zero; suc; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A block records the names it has declared. Declaring a name twice in one
-- block is an error, so the record never holds a duplicate.

infix 4 _∈ᵇ_

_∈ᵇ_ : ℕ → List ℕ → Bool
x ∈ᵇ [] = false
x ∈ᵇ (y ∷ ys) with x == y
... | true = true
... | false = x ∈ᵇ ys

declare : ℕ → List ℕ → Maybe (List ℕ)
declare x xs with x ∈ᵇ xs
... | true = nothing
... | false = just (x ∷ xs)

data Unique : List ℕ → Set where
  [] : Unique []
  _∷_ : ∀ {x xs} → (x ∈ᵇ xs) ≡ false → Unique xs → Unique (x ∷ xs)

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

-- A successful declaration keeps the record duplicate-free.
declare-unique : ∀ x xs ys → Unique xs → declare x xs ≡ just ys → Unique ys
declare-unique x xs ys unique p with x ∈ᵇ xs in fresh
declare-unique x xs .(x ∷ xs) unique refl | false = fresh ∷ unique

-- A name that is already declared is refused.
declare-duplicate : ∀ x xs → (x ∈ᵇ xs) ≡ true → declare x xs ≡ nothing
declare-duplicate x xs p rewrite p = refl

-- A fresh name is accepted and recorded.
declare-fresh : ∀ x xs → (x ∈ᵇ xs) ≡ false → declare x xs ≡ just (x ∷ xs)
declare-fresh x xs p rewrite p = refl

-- After a declaration the name is known, so declaring it again fails.
∈ᵇ-head : ∀ x xs → (x ∈ᵇ (x ∷ xs)) ≡ true
∈ᵇ-head x xs rewrite ==-refl x = refl

redeclare : ∀ x xs → declare x (x ∷ xs) ≡ nothing
redeclare x xs = declare-duplicate x (x ∷ xs) (∈ᵇ-head x xs)

-- A name may also be taken where the block stands: declared in a block around
-- it, or brought in by opening a module. What the name stands for there
-- decides whether a declaration may take it. The scope itself is not modeled;
-- a lookup in it is the `Maybe Kind` below.

infixr 5 _∨_

_∨_ : Bool → Bool → Bool
true ∨ _ = true
false ∨ b = b

¬ᵇ_ : Bool → Bool
¬ᵇ true = false
¬ᵇ false = true

-- What a name stands for, and what a declaration makes it stand for.
data Kind : Set where
  defines constructs projects : Kind

-- Constructors may share a name, and so may fields.
shares : Kind → Kind → Bool
shares constructs constructs = true
shares projects projects = true
shares _ _ = false

shared : Maybe Kind → Kind → Bool
shared nothing _ = false
shared (just found) naming = shares found naming

-- A name in scope is in the way, except inside a let, which may shadow it.
taken : Bool → Maybe Kind → Bool
taken _ nothing = false
taken inside-let (just _) = ¬ᵇ inside-let

-- Whether a declaration may take a name that stands for `found` where it is
-- written, and that its own block has `declared` or not.
admits : Bool → Maybe Kind → Bool → Kind → Bool
admits inside-let found declared naming =
  shared found naming ∨ ¬ᵇ (taken inside-let found ∨ declared)

∨-false : ∀ b → b ∨ false ≡ b
∨-false true = refl
∨-false false = refl

∨-true : ∀ b → b ∨ true ≡ true
∨-true true = refl
∨-true false = refl

-- A name that stands for nothing and is new to the block is admitted.
admits-free : ∀ inside-let naming → admits inside-let nothing false naming ≡ true
admits-free inside-let naming = refl

-- Outside a let, a name in scope is admitted exactly when it is shared.
admits-outside : ∀ found declared naming →
  admits false (just found) declared naming ≡ shares found naming
admits-outside found declared naming = ∨-false (shares found naming)

-- Nothing takes the name of a definition,
definition-refuses : ∀ declared naming →
  admits false (just defines) declared naming ≡ false
definition-refuses declared naming = refl

-- and a definition takes no name that is in scope.
definition-refused : ∀ found declared →
  admits false (just found) declared defines ≡ false
definition-refused defines declared = refl
definition-refused constructs declared = refl
definition-refused projects declared = refl

-- Only names of one kind are shared, whichever came first.
shares-same : ∀ a b → shares a b ≡ true → a ≡ b
shares-same constructs constructs refl = refl
shares-same projects projects refl = refl

shares-sym : ∀ a b → shares a b ≡ shares b a
shares-sym defines defines = refl
shares-sym defines constructs = refl
shares-sym defines projects = refl
shares-sym constructs defines = refl
shares-sym constructs constructs = refl
shares-sym constructs projects = refl
shares-sym projects defines = refl
shares-sym projects constructs = refl
shares-sym projects projects = refl

-- Inside a let only what the let itself declared is in the way.
admits-let : ∀ found naming → admits true found false naming ≡ true
admits-let nothing naming = refl
admits-let (just found) naming = ∨-true (shares found naming)

refuses-let : ∀ naming → admits true nothing true naming ≡ false
refuses-let naming = refl
