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
-- does not prove the bitwise padding formula (padding is any number here;
-- the next section models it as a remainder),
-- that machine integers do not overflow (reset refuses at max_int instead),
-- the owner check that rejects handles of another arena, or anything about
-- the bytes stored. It is not a refinement proof of the OxCaml code.

------------------------------------------------------------------------
-- Padding aligns the offset with the least waste

-- `alloc` pads the cursor by `-used land (alignment - 1)`. For a
-- power-of-two alignment A and `used ≥ 0` that is `(A - used mod A) mod A`;
-- the model takes this remainder form, with `mod` as Agda's builtin
-- `mod-helper`, and the conformance test checks the identity. It proves
-- that the padding is below A, that `used + padding` is a multiple of A,
-- and that no smaller padding aligns the offset. Capacity is handled by
-- the check above; machine integers are assumed not to overflow, as
-- `used` never exceeds the slab size.

module Padding (a : ℕ) where
  open import Agda.Builtin.Nat using (_*_; mod-helper)

  cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
  cong f refl = refl

  sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
  sym refl = refl

  trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
  trans refl q = q

  +-zero : ∀ n → n + 0 ≡ n
  +-zero zero = refl
  +-zero (suc n) = cong suc (+-zero n)

  +-suc : ∀ m n → m + suc n ≡ suc (m + n)
  +-suc zero n = refl
  +-suc (suc m) n = cong suc (+-suc m n)

  +-assoc : ∀ l m n → (l + m) + n ≡ l + (m + n)
  +-assoc zero m n = refl
  +-assoc (suc l) m n = cong suc (+-assoc l m n)

  +-comm : ∀ m n → m + n ≡ n + m
  +-comm zero n = sym (+-zero n)
  +-comm (suc m) n = trans (cong suc (+-comm m n)) (sym (+-suc n m))

  -- The alignment is `suc a`, so it is positive.
  mod : ℕ → ℕ
  mod n = mod-helper 0 a n a

  padding : ℕ → ℕ
  padding used = mod (suc a ∸ mod used)

  -- The remainder keeps what has been counted …
  mod-small : ∀ k r j → r ≤ j → mod-helper k a r j ≡ k + r
  mod-small k zero j below = sym (+-zero k)
  mod-small k (suc r) (suc j) (s≤s below) = trans (mod-small (suc k) r j below) (sym (+-suc k r))

  -- … restarts after a full turn …
  mod-turn : ∀ k j n → mod-helper k a (j + suc n) j ≡ mod n
  mod-turn k zero n = refl
  mod-turn k (suc j) n = mod-turn (suc k) j n

  -- … and stays below the alignment.
  mod-bound : ∀ k n j → k + j ≡ a → mod-helper k a n j ≤ a
  mod-bound k zero j same = ≤-trans (m≤m+n k j) (≡-≤ same)
    where
    ≡-≤ : ∀ {m n} → m ≡ n → m ≤ n
    ≡-≤ refl = ≤-refl
  mod-bound k (suc n) zero same = mod-bound 0 n a refl
  mod-bound k (suc n) (suc j) same = mod-bound (suc k) n j (trans (sym (+-suc k j)) same)

  -- Whole turns do not change the remainder.
  mod-turns : ∀ q n → mod (q * suc a + n) ≡ mod n
  mod-turns zero n = refl
  mod-turns (suc q) n =
    trans (cong mod (trans (+-assoc (suc a) (q * suc a) n)
            (sym (+-suc a (q * suc a + n)))))
      (trans (mod-turn 0 a (q * suc a + n)) (mod-turns q n))

  -- Every number is its remainder plus whole turns.
  data Split (n : ℕ) : Set where
    split : ∀ q → n ≡ mod n + q * suc a → Split n

  turns : ∀ k n j → k + j ≡ a → Σ ℕ (λ q → k + n ≡ mod-helper k a n j + q * suc a)
  turns k zero j same = 0 , refl
  turns k (suc n) zero same with turns 0 n a refl
  ... | q , equal = suc q ,
    trans (+-suc k n)
      (trans (cong (λ x → suc (x + n)) (trans (sym (+-zero k)) same))
        (trans (cong suc (cong (a +_) equal))
          (trans (cong suc (sym (+-assoc a (mod n) (q * suc a))))
            (trans (cong (λ x → suc (x + q * suc a)) (+-comm a (mod n)))
              (trans (cong suc (+-assoc (mod n) a (q * suc a)))
                (sym (+-suc (mod n) (a + q * suc a))))))))
  turns k (suc n) (suc j) same with turns (suc k) n j (trans (sym (+-suc k j)) same)
  ... | q , equal = q , trans (+-suc k n) equal

  split-of : ∀ n → Split n
  split-of n with turns 0 n a refl
  ... | q , equal = split q equal

  mod-below : ∀ n → mod n ≤ a
  mod-below n = mod-bound 0 n a refl

  padding-below : ∀ used → padding used ≤ a
  padding-below used = mod-below (suc a ∸ mod used)

  sub : ∀ {m} r → r ≤ m → r + (m ∸ r) ≡ m
  sub zero below = refl
  sub (suc r) (s≤s below) = cong suc (sub r below)

  ∸-+ : ∀ r → r ≤ a → r + (suc a ∸ r) ≡ suc a
  ∸-+ zero below = refl
  ∸-+ (suc r) below = cong suc (sub r (≤-trans (n≤1+n r) below))

  ∸-≤ : ∀ m n → m ∸ n ≤ m
  ∸-≤ m zero = ≤-refl
  ∸-≤ zero (suc n) = z≤n
  ∸-≤ (suc m) (suc n) = ≤-trans (∸-≤ m n) (n≤1+n m)

  -- Move the remainder next to the padding.
  regroup : ∀ r q p → (r + q * suc a) + p ≡ q * suc a + (r + p)
  regroup r q p =
    trans (+-assoc r (q * suc a) p)
      (trans (cong (r +_) (+-comm (q * suc a) p))
        (trans (sym (+-assoc r p (q * suc a))) (+-comm (r + p) (q * suc a))))

  ≡-≤ : ∀ {m n} → m ≡ n → m ≤ n
  ≡-≤ refl = ≤-refl

  plus-≤ : ∀ r {m n} → m ≤ n → r + m ≤ r + n
  plus-≤ zero q = q
  plus-≤ (suc r) q = s≤s (plus-≤ r q)

  fits : ∀ r p → suc r ≤ a → suc p ≤ a ∸ r → suc r + p ≤ a
  fits r p below smaller =
    ≤-trans (≡-≤ (sym (+-suc r p)))
      (≤-trans (plus-≤ r smaller) (≡-≤ (sub r (≤-trans (n≤1+n r) below))))

  -- A full turn leaves no remainder.
  mod-full : mod (suc a) ≡ 0
  mod-full = trans (cong mod (sym (trans (+-suc a 0) (cong suc (+-zero a))))) (mod-turn 0 a 0)

  aligned-from : ∀ r q → r ≤ a → mod ((r + q * suc a) + mod (suc a ∸ r)) ≡ 0
  aligned-from zero q below rewrite mod-full = mod-turns q 0
  aligned-from (suc r) q below
    rewrite mod-small 0 (a ∸ r) a (∸-≤ a r) =
    trans (cong mod (regroup (suc r) q (a ∸ r)))
      (trans (mod-turns q (suc r + (a ∸ r)))
        (trans (cong mod (∸-+ (suc r) below)) mod-full))

  -- The padded offset is aligned …
  aligned : ∀ used → mod (used + padding used) ≡ 0
  aligned used with split-of used
  ... | split q equal =
    trans (cong (λ u → mod (u + padding used)) equal)
      (aligned-from (mod used) q (mod-below used))

  least-from : ∀ r q p → r ≤ a → suc p ≤ mod (suc a ∸ r) →
    mod ((r + q * suc a) + p) ≡ 0 → ⊥
  least-from zero q p below smaller zeroed rewrite mod-full with smaller
  ... | ()
  least-from (suc r) q p below smaller zeroed
    rewrite mod-small 0 (a ∸ r) a (∸-≤ a r)
          | regroup (suc r) q p | mod-turns q (suc r + p)
          | mod-small 0 (suc r + p) a (fits r p below smaller)
    with zeroed
  ... | ()

  -- … and no smaller padding aligns it.
  least : ∀ used p → p < padding used → mod (used + p) ≡ 0 → ⊥
  least used p smaller zeroed with split-of used
  ... | split q equal =
    least-from (mod used) q p (mod-below used) smaller
      (trans (sym (cong (λ u → mod (u + p)) equal)) zeroed)
