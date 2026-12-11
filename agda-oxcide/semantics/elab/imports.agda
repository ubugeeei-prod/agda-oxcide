{-# OPTIONS --safe --without-K #-}

module imports where

open import Agda.Builtin.Nat using (zero; suc; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- Opening a module brings its names into scope, filtered by directives:
-- `using` keeps only the listed names (only), `hiding` removes the listed
-- names (without).

infix 4 _∈ᵇ_

_∈ᵇ_ : ℕ → List ℕ → Bool
x ∈ᵇ [] = false
x ∈ᵇ (y ∷ ys) with x == y
... | true = true
... | false = x ∈ᵇ ys

not : Bool → Bool
not true = false
not false = true

filter : (ℕ → Bool) → List ℕ → List ℕ
filter p [] = []
filter p (x ∷ xs) with p x
... | true = x ∷ filter p xs
... | false = filter p xs

only : List ℕ → List ℕ → List ℕ
only names exported = filter (λ x → x ∈ᵇ names) exported

without : List ℕ → List ℕ → List ℕ
without names exported = filter (λ x → not (x ∈ᵇ names)) exported

==-sound : ∀ m n → (m == n) ≡ true → m ≡ n
==-sound zero zero r = refl
==-sound (suc m) (suc n) r rewrite ==-sound m n r = refl

-- A name that passes the filter satisfies it.
filter-sound : ∀ p x xs → (x ∈ᵇ filter p xs) ≡ true → p x ≡ true
filter-sound p x (y ∷ ys) q with p y in holds
filter-sound p x (y ∷ ys) q | true with x == y in same
filter-sound p x (y ∷ ys) q | true | true rewrite ==-sound x y same = holds
filter-sound p x (y ∷ ys) q | true | false = filter-sound p x ys q
filter-sound p x (y ∷ ys) q | false = filter-sound p x ys q

-- Only listed names are opened by `using` …
only-listed : ∀ names exported x →
  (x ∈ᵇ only names exported) ≡ true → (x ∈ᵇ names) ≡ true
only-listed names exported x q = filter-sound (λ y → y ∈ᵇ names) x exported q

not-true : ∀ b → not b ≡ true → b ≡ false
not-true false p = refl

-- … and a hidden name is never opened.
without-removes : ∀ names exported x →
  (x ∈ᵇ without names exported) ≡ true → (x ∈ᵇ names) ≡ false
without-removes names exported x q =
  not-true (x ∈ᵇ names) (filter-sound (λ y → not (y ∈ᵇ names)) x exported q)

-- Opening everything changes nothing; opening nothing opens nothing.
without-nothing : ∀ exported → without [] exported ≡ exported
without-nothing [] = refl
without-nothing (x ∷ xs) rewrite without-nothing xs = refl

only-nothing : ∀ exported → only [] exported ≡ []
only-nothing [] = refl
only-nothing (x ∷ xs) = only-nothing xs

-- An opening may bring a name that already stands for something. The name
-- then stands for one definition, for constructors that share it, or for
-- several things, and a name that stands for several things cannot be used.
-- Definitions are told apart by a number. Fields, which also share a name,
-- are not modeled.

data Meaning : Set where
  one : ℕ → Meaning
  constructors : List ℕ → Meaning
  several : Meaning

infixr 5 _++_

_++_ : List ℕ → List ℕ → List ℕ
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

-- The constructors brought later come first; those already there follow,
-- each once.
merge : List ℕ → List ℕ → List ℕ
merge after before = after ++ without after before

overlay : Meaning → Meaning → Meaning
overlay (one a) (one b) with a == b
... | true = one b
... | false = several
overlay (constructors before) (constructors after) =
  constructors (merge after before)
overlay _ _ = several

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

-- A definition reached a second way is itself.
overlay-same : ∀ a → overlay (one a) (one a) ≡ one a
overlay-same a rewrite ==-refl a = refl

-- Two definitions leave the name ambiguous.
overlay-different : ∀ a b → (a == b) ≡ false → overlay (one a) (one b) ≡ several
overlay-different a b p rewrite p = refl

-- An ambiguous name stays ambiguous, whatever is opened over it and
-- whatever it is opened over.
several-left : ∀ m → overlay several m ≡ several
several-left m = refl

several-right : ∀ m → overlay m several ≡ several
several-right (one a) = refl
several-right (constructors cs) = refl
several-right several = refl

opened : Meaning → List Meaning → Meaning
opened m [] = m
opened m (n ∷ ns) = opened (overlay m n) ns

several-stays : ∀ ms → opened several ms ≡ several
several-stays [] = refl
several-stays (m ∷ ms) = several-stays ms

-- Constructors stand side by side: none is lost, whichever opening brought it.
∈ᵇ-++ˡ : ∀ x xs ys → (x ∈ᵇ xs) ≡ true → (x ∈ᵇ (xs ++ ys)) ≡ true
∈ᵇ-++ˡ x (y ∷ xs) ys p with x == y
... | true = refl
... | false = ∈ᵇ-++ˡ x xs ys p

∈ᵇ-++ʳ : ∀ x xs ys → (x ∈ᵇ ys) ≡ true → (x ∈ᵇ (xs ++ ys)) ≡ true
∈ᵇ-++ʳ x [] ys p = p
∈ᵇ-++ʳ x (y ∷ xs) ys p with x == y
... | true = refl
... | false = ∈ᵇ-++ʳ x xs ys p

-- A name that satisfies the filter passes it.
filter-complete : ∀ p x xs → p x ≡ true → (x ∈ᵇ xs) ≡ true →
  (x ∈ᵇ filter p xs) ≡ true
filter-complete p x (y ∷ ys) holds q with x == y in same
filter-complete p x (y ∷ ys) holds q | true
  rewrite ==-sound x y same | holds | ==-refl y = refl
filter-complete p x (y ∷ ys) holds q | false with p y
... | true rewrite same = filter-complete p x ys holds q
... | false = filter-complete p x ys holds q

not-false : ∀ b → b ≡ false → not b ≡ true
not-false false refl = refl

merge-after : ∀ x after before →
  (x ∈ᵇ after) ≡ true → (x ∈ᵇ merge after before) ≡ true
merge-after x after before p = ∈ᵇ-++ˡ x after (without after before) p

merge-before′ : ∀ x after before b → (x ∈ᵇ after) ≡ b →
  (x ∈ᵇ before) ≡ true → (x ∈ᵇ merge after before) ≡ true
merge-before′ x after before true known p =
  ∈ᵇ-++ˡ x after (without after before) known
merge-before′ x after before false known p =
  ∈ᵇ-++ʳ x after (without after before)
    (filter-complete (λ y → not (y ∈ᵇ after)) x before
      (not-false (x ∈ᵇ after) known) p)

merge-before : ∀ x after before →
  (x ∈ᵇ before) ≡ true → (x ∈ᵇ merge after before) ≡ true
merge-before x after before = merge-before′ x after before (x ∈ᵇ after) refl

-- What a public opening brings becomes the module's own, so there two
-- meanings of one name must be compatible. What is admitted that way never
-- leaves an exported name ambiguous.
compatible : Meaning → Meaning → Bool
compatible (one a) (one b) = a == b
compatible (constructors _) (constructors _) = true
compatible _ _ = false

incompatible-several : ∀ m n → compatible m n ≡ false → overlay m n ≡ several
incompatible-several (one a) (one b) p rewrite p = refl
incompatible-several (one a) (constructors cs) p = refl
incompatible-several (one a) several p = refl
incompatible-several (constructors cs) (one b) p = refl
incompatible-several (constructors cs) several p = refl
incompatible-several several n p = refl

-- Renaming and module names are covered by the executable cases.

-- A single qualified spelling selects a constructor through its expected type.
module ConstructorExports where
  data Left : Set where
    pack : ℕ → Left

  data Right : Set where
    pack : Bool → Right

open ConstructorExports using (Left; Right; pack)

read-left : Left → ℕ
read-left (pack n) = n

read-right : Right → Bool
read-right (pack b) = b

exported-left : read-left (ConstructorExports.pack 3) ≡ 3
exported-left = refl

exported-right : read-right (ConstructorExports.pack true) ≡ true
exported-right = refl

-- The qualified view changes only for the same file and the still-bound path.
-- Booleans stand for the file-key and physical-view comparisons. The opening
-- directive is represented independently by 'only' above.
reopen : Bool → Bool → List ℕ → List ℕ → List ℕ
reopen true true selected exported = exported
reopen true false selected exported = selected
reopen false _ selected exported = selected

reopen-exported : ∀ selected exported →
  reopen true true selected exported ≡ exported
reopen-exported selected exported = refl

reopen-other-file : ∀ own selected exported →
  reopen false own selected exported ≡ selected
reopen-other-file own selected exported = refl

reopen-rebound : ∀ selected exported →
  reopen true false selected exported ≡ selected
reopen-rebound selected exported = refl

module RenamedFixity where
  open import Agda.Builtin.Nat using (_+_; _-_)

  module Arithmetic where
    infixr 5 _⊖_
    _⊖_ : ℕ → ℕ → ℕ
    _⊖_ = _-_

  open Arithmetic using (_⊖_)
  open Arithmetic renaming (_⊖_ to infixl 8.5 _⊘_)

  original : 9 ⊖ 4 ⊖ 2 ≡ 7
  original = refl

  renamed : 9 ⊘ 4 ⊘ 2 ≡ 3
  renamed = refl

  precedence : 12 ⊘ 7 + 1 ≡ 6
  precedence = refl
