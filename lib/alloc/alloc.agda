{-# OPTIONS --safe --without-K #-}

module alloc where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma using (Σ; _,_)

-- A bump arena hands out byte ranges of one fixed slab. Every handle carries
-- the generation it was allocated in, and reset starts a new generation
-- instead of clearing bytes. The laws below are what makes that safe.

data ⊥ : Set where

infix 3 ¬_

¬_ : Set → Set
¬ A = A → ⊥

infixr 2 _×_

_×_ : Set → Set → Set
A × B = Σ A (λ _ → B)

infix 4 _≤_ _<_

data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

_<_ : ℕ → ℕ → Set
m < n = suc m ≤ n

≤-refl : ∀ {n} → n ≤ n
≤-refl {zero} = z≤n
≤-refl {suc n} = s≤s ≤-refl

≤-trans : ∀ {l m n} → l ≤ m → m ≤ n → l ≤ n
≤-trans z≤n q = z≤n
≤-trans (s≤s p) (s≤s q) = s≤s (≤-trans p q)

n≤1+n : ∀ n → n ≤ suc n
n≤1+n zero = z≤n
n≤1+n (suc n) = s≤s (n≤1+n n)

m≤m+n : ∀ m n → m ≤ m + n
m≤m+n zero n = z≤n
m≤m+n (suc m) n = s≤s (m≤m+n m n)

<-irrefl : ∀ {n} → ¬ (n < n)
<-irrefl (s≤s p) = <-irrefl p

infixl 6 _∸_

_∸_ : ℕ → ℕ → ℕ
m ∸ zero = m
zero ∸ suc n = zero
suc m ∸ suc n = m ∸ n

------------------------------------------------------------------------
-- The capacity check

-- The arena never computes used + padding + size, which could overflow a
-- machine integer. It compares the request with what remains, by
-- subtraction. The three lemmas relate the two forms.
m+n≤o⇒m≤o : ∀ m {n o} → m + n ≤ o → m ≤ o
m+n≤o⇒m≤o zero p = z≤n
m+n≤o⇒m≤o (suc m) (s≤s p) = s≤s (m+n≤o⇒m≤o m p)

m+n≤o⇒n≤o∸m : ∀ m {n o} → m + n ≤ o → n ≤ o ∸ m
m+n≤o⇒n≤o∸m zero p = p
m+n≤o⇒n≤o∸m (suc m) (s≤s p) = m+n≤o⇒n≤o∸m m p

n≤o∸m⇒m+n≤o : ∀ {m n o} → m ≤ o → n ≤ o ∸ m → m + n ≤ o
n≤o∸m⇒m+n≤o z≤n q = q
n≤o∸m⇒m+n≤o (s≤s p) q = s≤s (n≤o∸m⇒m+n≤o p q)

-- A request that passes the check ends inside the slab …
check-sound : ∀ {u c} p s → u ≤ c → p ≤ c ∸ u → s ≤ (c ∸ u) ∸ p →
  (u + p) + s ≤ c
check-sound p s z≤n pad size = n≤o∸m⇒m+n≤o pad size
check-sound p s (s≤s used) pad size = s≤s (check-sound p s used pad size)

-- … and a request that ends inside the slab is never refused.
check-complete : ∀ u p {s c} → (u + p) + s ≤ c →
  (p ≤ c ∸ u) × (s ≤ (c ∸ u) ∸ p)
check-complete zero p fits = m+n≤o⇒m≤o p fits , m+n≤o⇒n≤o∸m p fits
check-complete (suc u) p (s≤s fits) = check-complete u p fits

------------------------------------------------------------------------
-- Arenas, handles, and the two operations that change an arena

record Arena : Set where
  constructor arena
  field
    capacity used generation : ℕ

open Arena

record Handle : Set where
  constructor handle
  field
    stamp offset length : ℕ

open Handle

infix 4 _⟶_ _⟶*_

-- alloc skips p padding bytes and takes the next s; reset forgets everything.
data _⟶_ : Arena → Arena → Set where
  alloc : ∀ {c u g} p s → (u + p) + s ≤ c →
    arena c u g ⟶ arena c ((u + p) + s) g
  reset : ∀ {c u g} → arena c u g ⟶ arena c zero (suc g)

infixr 5 _◅_

data _⟶*_ : Arena → Arena → Set where
  ε : ∀ {a} → a ⟶* a
  _◅_ : ∀ {a b c} → a ⟶ b → b ⟶* c → a ⟶* c

-- The handle that alloc publishes.
fresh : (u g p s : ℕ) → Handle
fresh u g p s = handle g (u + p) s

-- What every access checks: the generation is current and the range lies
-- below the cursor.
record Valid (a : Arena) (h : Handle) : Set where
  constructor valid
  field
    current : stamp h ≡ generation a
    inside : offset h + length h ≤ used a

------------------------------------------------------------------------
-- Ranges stay inside the slab and never overlap

-- The cursor never passes the capacity, whatever happens to the arena.
used≤capacity : ∀ {a b} → used a ≤ capacity a → a ⟶* b → used b ≤ capacity b
used≤capacity bound ε = bound
used≤capacity bound (alloc p s fits ◅ rest) = used≤capacity fits rest
used≤capacity bound (reset ◅ rest) = used≤capacity z≤n rest

-- So a valid handle only ever addresses bytes of the slab.
valid⇒in-slab : ∀ {a h} → used a ≤ capacity a → Valid a h →
  offset h + length h ≤ capacity a
valid⇒in-slab bound (valid current inside) = ≤-trans inside bound

-- A new handle is valid at once …
fresh-valid : ∀ c u g p s → Valid (arena c ((u + p) + s) g) (fresh u g p s)
fresh-valid c u g p s = valid refl ≤-refl

-- … it begins after every range that is still valid, so it shares no byte
-- with a handle given out earlier …
fresh-disjoint : ∀ {c u g h} p s → Valid (arena c u g) h →
  offset h + length h ≤ offset (fresh u g p s)
fresh-disjoint {u = u} p s (valid current inside) = ≤-trans inside (m≤m+n u p)

-- … and allocating again does not invalidate the handles already given out.
alloc-preserves : ∀ {c u g h} p s → Valid (arena c u g) h →
  Valid (arena c ((u + p) + s) g) h
alloc-preserves {u = u} p s (valid current inside) =
  valid current (≤-trans inside (≤-trans (m≤m+n u p) (m≤m+n (u + p) s)))

------------------------------------------------------------------------
-- A stale handle stays stale

-- Generations only grow.
generation-mono : ∀ {a b} → a ⟶* b → generation a ≤ generation b
generation-mono ε = ≤-refl
generation-mono (alloc p s fits ◅ rest) = generation-mono rest
generation-mono (reset ◅ rest) = ≤-trans (n≤1+n _) (generation-mono rest)

-- Once the arena is reset, a handle from before is rejected for good: no
-- sequence of later allocations and resets brings its generation back, even
-- though the same bytes are handed out again.
stale-forever : ∀ {c u g b h} → Valid (arena c u g) h →
  arena c zero (suc g) ⟶* b → ¬ Valid b h
stale-forever {b = arena _ _ _} {h = handle _ _ _}
  (valid refl _) later (valid refl _) = <-irrefl (generation-mono later)

-- This models the cursor and the generation stamp as unbounded naturals. It
-- does not prove the bitwise padding formula (padding is any number here),
-- that machine integers do not overflow (reset refuses at max_int instead),
-- the owner check that rejects handles of another arena, or anything about
-- the bytes stored. It is not a refinement proof of the OxCaml code.
