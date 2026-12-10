{-# OPTIONS --safe --without-K #-}

module directives where

open import Agda.Builtin.Nat using () renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- After the name of a module that is opened or imported stand any number of
-- clauses, in any order: names to use, names to hide, renamings, and whether
-- the opening is public. Names are numbers here, and a renaming is the name
-- it renames; what a directive then selects is specified with the
-- elaboration of imports.

data Clause : Set where
  uses hides renames : List ℕ → Clause
  exports : Clause

-- What the clauses come to: the names used, if any clause said so, the
-- names hidden, the renamings, and whether the opening is public.
data Directive : Set where
  directive : Maybe (List ℕ) → List ℕ → List ℕ → Bool → Directive

infixr 5 _++_

_++_ : List ℕ → List ℕ → List ℕ
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

listed : Maybe (List ℕ) → List ℕ
listed nothing = []
listed (just xs) = xs

step : Directive → Clause → Directive
step (directive u h r p) (uses xs) = directive (just (listed u ++ xs)) h r p
step (directive u h r p) (hides xs) = directive u (h ++ xs) r p
step (directive u h r p) (renames xs) = directive u h (r ++ xs) p
step (directive u h r p) exports = directive u h r true

collect : Directive → List Clause → Directive
collect d [] = d
collect d (c ∷ cs) = collect (step d c) cs

none : Directive
none = directive nothing [] [] false

-- No clause at all restricts nothing.
collect-none : collect none [] ≡ none
collect-none = refl

++-assoc : ∀ xs ys zs → (xs ++ ys) ++ zs ≡ xs ++ (ys ++ zs)
++-assoc [] ys zs = refl
++-assoc (x ∷ xs) ys zs rewrite ++-assoc xs ys zs = refl

-- Lists of one kind are joined in the order they are written: two `using`
-- clauses are one clause with both lists.
uses-join : ∀ d xs ys → step (step d (uses xs)) (uses ys) ≡ step d (uses (xs ++ ys))
uses-join (directive u h r p) xs ys rewrite ++-assoc (listed u) xs ys = refl

hides-join : ∀ d xs ys → step (step d (hides xs)) (hides ys) ≡ step d (hides (xs ++ ys))
hides-join (directive u h r p) xs ys rewrite ++-assoc h xs ys = refl

-- Clauses of different kinds do not interfere, so their order does not
-- matter.
uses-hides : ∀ d xs ys → step (step d (uses xs)) (hides ys) ≡ step (step d (hides ys)) (uses xs)
uses-hides (directive u h r p) xs ys = refl

uses-renames : ∀ d xs ys →
  step (step d (uses xs)) (renames ys) ≡ step (step d (renames ys)) (uses xs)
uses-renames (directive u h r p) xs ys = refl

hides-renames : ∀ d xs ys →
  step (step d (hides xs)) (renames ys) ≡ step (step d (renames ys)) (hides xs)
hides-renames (directive u h r p) xs ys = refl

-- Saying `public` twice says it once.
exports-once : ∀ d → step (step d exports) exports ≡ step d exports
exports-once (directive u h r p) = refl

-- An empty `using` is not no `using`: it uses nothing.
uses-nothing : step none (uses []) ≡ directive (just []) [] [] false
uses-nothing = refl

-- Only a `using` clause restricts the names: without one, every name that is
-- not hidden is opened.
restricts : Clause → Bool
restricts (uses _) = true
restricts _ = false

any : List Clause → Bool
any [] = false
any (c ∷ cs) with restricts c
... | true = true
... | false = any cs

used : Directive → Maybe (List ℕ)
used (directive u h r p) = u

step-unrestricted : ∀ d c → restricts c ≡ false → used (step d c) ≡ used d
step-unrestricted (directive u h r p) (hides xs) q = refl
step-unrestricted (directive u h r p) (renames xs) q = refl
step-unrestricted (directive u h r p) exports q = refl

unrestricted : ∀ d cs → any cs ≡ false → used (collect d cs) ≡ used d
unrestricted d [] q = refl
unrestricted d (c ∷ cs) q with restricts c in known
... | false rewrite unrestricted (step d c) cs q = step-unrestricted d c known
