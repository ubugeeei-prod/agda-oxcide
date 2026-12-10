{-# OPTIONS --safe --without-K #-}

module intern where

open import Agda.Builtin.Nat using (zero; suc; _+_; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A store gives each spelling (a sequence of bytes) one identity. The model
-- keeps the entries in a list, newest first, and numbers them densely.

data ⊥ : Set where

⊥-elim : ∀ {A : Set} → ⊥ → A
⊥-elim ()

infix 4 _≤_ _<_

data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

_<_ : ℕ → ℕ → Set
m < n = suc m ≤ n

≤-refl : ∀ n → n ≤ n
≤-refl zero = z≤n
≤-refl (suc n) = s≤s (≤-refl n)

≤-step : ∀ {m n} → m ≤ n → m ≤ suc n
≤-step z≤n = z≤n
≤-step (s≤s p) = s≤s (≤-step p)

<-irrefl : ∀ {n} → n < n → ⊥
<-irrefl (s≤s p) = <-irrefl p

------------------------------------------------------------------------
-- Spellings are compared exactly

infixr 6 _∧_

_∧_ : Bool → Bool → Bool
true ∧ b = b
false ∧ b = false

infix 4 _≟_

_≟_ : List ℕ → List ℕ → Bool
[] ≟ [] = true
[] ≟ (_ ∷ _) = false
(_ ∷ _) ≟ [] = false
(x ∷ xs) ≟ (y ∷ ys) = (x == y) ∧ (xs ≟ ys)

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

==-sound : ∀ m n → (m == n) ≡ true → m ≡ n
==-sound zero zero p = refl
==-sound (suc m) (suc n) p rewrite ==-sound m n p = refl

-- A spelling always matches itself, so a stored spelling is found again.
≟-refl : ∀ xs → (xs ≟ xs) ≡ true
≟-refl [] = refl
≟-refl (x ∷ xs) rewrite ==-refl x = ≟-refl xs

-- A match means the same length and the same bytes: no two different
-- spellings are ever confused, whatever their hashes.
≟-sound : ∀ xs ys → (xs ≟ ys) ≡ true → xs ≡ ys
≟-sound [] [] p = refl
≟-sound (x ∷ xs) (y ∷ ys) p with x == y in same
... | true rewrite ==-sound x y same | ≟-sound xs ys p = refl

-- Comparing cached hashes first only skips entries that cannot match.
hash-filter : ∀ (hash : List ℕ → ℕ) xs ys →
  ((hash xs == hash ys) ∧ (xs ≟ ys)) ≡ (xs ≟ ys)
hash-filter hash xs ys with xs ≟ ys in same
... | true rewrite ≟-sound xs ys same | ==-refl (hash ys) = refl
... | false with hash xs == hash ys
...   | true = refl
...   | false = refl

------------------------------------------------------------------------
-- Lookup and insertion

data Entry : Set where
  entry : (identity : ℕ) (spelling : List ℕ) → Entry

size : List Entry → ℕ
size [] = zero
size (_ ∷ es) = suc (size es)

lookup : List ℕ → List Entry → Maybe ℕ
lookup bs [] = nothing
lookup bs (entry i s ∷ es) with bs ≟ s
... | true = just i
... | false = lookup bs es

record Interned : Set where
  constructor interned
  field
    identity : ℕ
    entries : List Entry

open Interned

-- A hit returns the existing identity and the same store. A miss numbers the
-- new entry with the current count.
intern : List ℕ → List Entry → Interned
intern bs es with lookup bs es
... | just i = interned i es
... | nothing = interned (size es) (entry (size es) bs ∷ es)

-- Interning is canonical: the returned identity is the one later lookups and
-- later interns of the same spelling find.
intern-found : ∀ bs es →
  lookup bs (entries (intern bs es)) ≡ just (identity (intern bs es))
intern-found bs es with lookup bs es in found
... | just i = found
... | nothing rewrite ≟-refl bs = refl

-- A hit changes nothing, so it needs no entry or byte budget.
intern-hit : ∀ bs es i → lookup bs es ≡ just i → intern bs es ≡ interned i es
intern-hit bs es i found rewrite found = refl

hit≢miss : ∀ {m : Maybe ℕ} {i} → m ≡ just i → m ≡ nothing → ⊥
hit≢miss refl ()

insert-stable : ∀ bs cs es i j → lookup bs es ≡ nothing →
  lookup cs es ≡ just i → lookup cs (entry j bs ∷ es) ≡ just i
insert-stable bs cs es i j miss found with cs ≟ bs in same
... | false = found
... | true with ≟-sound cs bs same
...   | refl = ⊥-elim (hit≢miss found miss)

-- Interning any spelling never changes the identity of a published one.
intern-stable : ∀ bs cs es i →
  lookup cs es ≡ just i → lookup cs (entries (intern bs es)) ≡ just i
intern-stable bs cs es i found with lookup bs es in miss
... | just _ = found
... | nothing = insert-stable bs cs es i (size es) miss found

------------------------------------------------------------------------
-- Dense identities

-- Stores built by `intern` number their entries 0, 1, 2, … in insertion order.
data Dense : List Entry → Set where
  empty : Dense []
  insert : ∀ {es} s → Dense es → Dense (entry (size es) s ∷ es)

intern-dense : ∀ bs es → Dense es → Dense (entries (intern bs es))
intern-dense bs es d with lookup bs es
... | just _ = d
... | nothing = insert bs d

-- Every identity is below the count, so it indexes a table of that size.
lookup-bounded : ∀ bs {es} i → Dense es → lookup bs es ≡ just i → i < size es
lookup-bounded bs i (insert {es} s d) found with bs ≟ s
lookup-bounded bs .(size es) (insert {es} s d) refl | true = ≤-refl (suc (size es))
lookup-bounded bs i (insert {es} s d) found | false =
  ≤-step (lookup-bounded bs i d found)

-- One identity names one spelling: different spellings get different symbols.
lookup-injective : ∀ as bs {es} i → Dense es →
  lookup as es ≡ just i → lookup bs es ≡ just i → as ≡ bs
lookup-injective as bs i (insert {es} s d) p q with as ≟ s in left | bs ≟ s in right
lookup-injective as bs i (insert {es} s d) p q | true | true
  rewrite ≟-sound as s left | ≟-sound bs s right = refl
lookup-injective as bs .(size es) (insert {es} s d) refl q | true | false =
  ⊥-elim (<-irrefl (lookup-bounded bs (size es) d q))
lookup-injective as bs .(size es) (insert {es} s d) p refl | false | true =
  ⊥-elim (<-irrefl (lookup-bounded as (size es) d p))
lookup-injective as bs i (insert {es} s d) p q | false | false =
  lookup-injective as bs i d p q

------------------------------------------------------------------------
-- Quotas

-- One immutable quota: spend `requested` out of `remaining`, or refuse.
reserve : ℕ → ℕ → Maybe ℕ
reserve remaining zero = just remaining
reserve zero (suc requested) = nothing
reserve (suc remaining) (suc requested) = reserve remaining requested

-- A granted reservation never adds credit …
reserve-≤ : ∀ remaining requested left →
  reserve remaining requested ≡ just left → left ≤ remaining
reserve-≤ remaining zero .remaining refl = ≤-refl remaining
reserve-≤ (suc remaining) (suc requested) left granted =
  ≤-step (reserve-≤ remaining requested left granted)

-- … and spends exactly what was requested.
reserve-conserves : ∀ remaining requested left →
  reserve remaining requested ≡ just left → requested + left ≡ remaining
reserve-conserves remaining zero .remaining refl = refl
reserve-conserves (suc remaining) (suc requested) left granted
  rewrite reserve-conserves remaining requested left granted = refl

charge : ℕ → ℕ → ℕ
charge remaining requested with reserve remaining requested
... | just left = left
... | nothing = remaining

-- A refused reservation leaves the credit untouched.
charge-refused : ∀ remaining requested →
  reserve remaining requested ≡ nothing → charge remaining requested ≡ remaining
charge-refused remaining requested refused rewrite refused = refl

-- This is a list model. It does not prove that the OxCaml store refines it:
-- the bucket array and its indexing by hash, growth, collision-chain limits,
-- the separate entry, byte, and spelling quotas, machine integers, owner
-- checks, and exception atomicity are covered by the executable tests.
