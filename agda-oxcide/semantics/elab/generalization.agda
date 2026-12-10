{-# OPTIONS --safe --without-K #-}

module generalization where

open import Agda.Primitive using (Level; lzero; lsuc; _⊔_)
open import Agda.Builtin.Nat using (zero; suc; _+_; _<_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)

module IndexedRelation where
  private
    variable
      a b c ℓ : Level
      A : Set a
      B : Set b
      R : A → B → Set ℓ

  infixr 5 _∷_

  data Pointwise {A : Set a} {B : Set b} (R : A → B → Set ℓ) : List A → List B → Set (a ⊔ b ⊔ ℓ) where
    [] : Pointwise R [] []
    _∷_ : ∀ {x y xs ys} → R x y → Pointwise R xs ys → Pointwise R (x ∷ xs) (y ∷ ys)

  -- Once R is generalized, the head R determines the indices of rel.
  fold : (P : ∀ {xs ys} → Pointwise R xs ys → Set c) →
         (∀ {x y xs ys} {tail : Pointwise R xs ys} → (rel : R x y) → P tail → P (rel ∷ tail)) →
         P [] → ∀ {xs ys} (proof : Pointwise R xs ys) → P proof
  fold P step base [] = base
  fold P step base (rel ∷ tail) = step rel (fold P step base tail)

  one : fold {R = _≡_} (λ _ → ℕ) (λ _ count → suc count) 0 ((refl {x = 3}) ∷ []) ≡ 1
  one = refl

-- A signature is elaborated with a metavariable for each generalizable
-- variable it mentions. Those that are left unsolved become hidden
-- arguments: the metavariables are replaced by new variables.
--
-- Terms here have the variables of the context the signature stands in,
-- numbered from the outside, and metavariables. The new variables are
-- numbered after the context's.

infixl 7 _·_

data Term : Set where
  var : ℕ → Term
  meta : ℕ → Term
  _·_ : Term → Term → Term

-- The metavariables to abstract are the first count of them: metavariable
-- i becomes variable k + i, where k is the size of the context.
pick : Bool → ℕ → ℕ → Term
pick true k i = var (k + i)
pick false k i = meta i

abstract-metas : ℕ → ℕ → Term → Term
abstract-metas count k (var x) = var x
abstract-metas count k (meta i) = pick (i < count) k i
abstract-metas count k (s · t) =
  abstract-metas count k s · abstract-metas count k t

-- Putting the metavariables back: a variable beyond the context was one.
_∸_ : ℕ → ℕ → ℕ
m ∸ zero = m
zero ∸ suc n = zero
suc m ∸ suc n = m ∸ n

back : Bool → ℕ → ℕ → Term
back true k x = var x
back false k x = meta (x ∸ k)

restore : ℕ → Term → Term
restore k (var x) = back (x < k) k x
restore k (meta i) = meta i
restore k (s · t) = restore k s · restore k t

-- A term of the context mentions only the context's variables.
data Scoped (k : ℕ) : Term → Set where
  var : ∀ {x} → (x < k) ≡ true → Scoped k (var x)
  meta : ∀ i → Scoped k (meta i)
  _·_ : ∀ {s t} → Scoped k s → Scoped k t → Scoped k (s · t)

+-∸ : ∀ k i → (k + i) ∸ k ≡ i
+-∸ zero i = refl
+-∸ (suc k) i = +-∸ k i

beyond : ∀ k i → (k + i < k) ≡ false
beyond zero i = refl
beyond (suc k) i = beyond k i

restore-pick : ∀ b k i → restore k (pick b k i) ≡ meta i
restore-pick false k i = refl
restore-pick true k i rewrite beyond k i | +-∸ k i = refl

-- Nothing is lost: the term can be had back from its generalization. So
-- two signatures with the same generalization were the same signature.
restore-abstract : ∀ count k {t} → Scoped k t →
  restore k (abstract-metas count k t) ≡ t
restore-abstract count k (var {x} p) rewrite p = refl
restore-abstract count k (meta i) = restore-pick (i < count) k i
restore-abstract count k (s · t)
  rewrite restore-abstract count k s | restore-abstract count k t = refl

-- A signature that mentions no generalizable variable is left as it is.
unchanged : ∀ k t → abstract-metas 0 k t ≡ t
unchanged k (var x) = refl
unchanged k (meta i) = refl
unchanged k (s · t) rewrite unchanged k s | unchanged k t = refl

-- What the rule means for a signature. The variables that the type of a
-- variable mentions are that variable's own: A and B below each have a
-- level, so conv applies at two universes at once.
variable
  a : Level
  A B : Set a

conv : (A → B) → A → B
conv f x = f x

two-universes : (Set → ℕ) → Set → ℕ
two-universes = conv

-- The arguments stand in the order the variables are first needed, each
-- after the variables its type mentions.
in-order : (Set → ℕ) → Set → ℕ
in-order = conv {lsuc lzero} {Set} {lzero} {ℕ}

-- An equation can make an earlier variable depend on a later one.
module Dependency where
  data Cell (n : ℕ) : Set where
    box : Cell n

  variable
    T : Set
    x : T
    n : ℕ

  swap : x ≡ box {n = n} → box {n = n} ≡ x
  swap refl = refl

  ordered : box {n = 0} ≡ box {n = 0}
  ordered = swap {0} {box} refl

-- A nested section's parameter of the same spelling does not change an
-- earlier variable's type. The variable still takes a natural number
-- when the nested section's parameter is Bool.
module Declaring (X : Set) where
  variable
    u : X

  module Using (X : Set) where
    keep : X → u ≡ u
    keep x = refl

capture : Declaring.Using.keep ℕ Bool {u = 0} true ≡ refl
capture = refl

-- A generalizable record is one argument even when several of its fields
-- are ordinary types that could separately have been generalized.
module Records where
  record PairOfTypes : Set₁ where
    field
      left right : Set

  variable
    R : PairOfTypes

  module _ (r : PairOfTypes) where
    record Box : Set where
      field value : PairOfTypes.left r

  get : Box R → PairOfTypes.left R
  get = Box.value

  example : PairOfTypes
  example = record { left = ℕ ; right = Bool }

  gets-value : get {R = example} (record { value = 7 }) ≡ 7
  gets-value = refl

module RetryIndex where
  data At : ℕ → Set where
    here : (n : ℕ) → At (suc n)

  position : ∀ {n} → At n → ℕ
  position (here n) = n

  lower : ∀ {n} (i : At (suc n)) → n ≡ position i → ℕ
  lower (here n) _ = n

  variable
    n : ℕ
    i j : At n

  -- The proofs determine the index after the occurrences of i and j in
  -- lower. The two indices therefore use suc n with no new argument.
  known : ∀ {p : n ≡ position i} {q : n ≡ position j} →
          lower i p ≡ lower j q → n ≡ position i
  known {n} {i} {j} {p} {q} _ = p

  sample : known {2} {here 2} {here 2} {refl} {refl} refl ≡ refl
  sample = refl

module CapturedValues where
  data Tagged (T : Set a) : Set a where
    tag : T → ℕ → Tagged T

  observe : Tagged A → ℕ
  observe (tag _ n) = n

  inferred : (x : Tagged A) → let n = observe x in suc n ≡ suc (observe x)
  inferred x = refl

  annotated : (x : Tagged A) →
    let n : ℕ
        n = observe x
    in suc n ≡ suc (observe x)
  annotated x = refl

  record Pair : Set where
    constructor pair
    field first second : ℕ

  both : Tagged A → Pair
  both x = pair (observe x) zero

  projected : (x : Tagged A) →
    let (pair n _) = both x in suc n ≡ suc (observe x)
  projected x = refl
