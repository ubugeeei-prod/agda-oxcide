{-# OPTIONS --safe --without-K #-}

module workspace where

open import Agda.Builtin.Nat using (zero; suc; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A document is a versioned snapshot of source text plus cached results. Two
-- things keep it honest: versions only move forward, and a cached result is
-- reused only for the revision of the text it was computed from.

data ⊥ : Set where

⊥-elim : ∀ {A : Set} → ⊥ → A
⊥-elim ()

infix 3 ¬_

¬_ : Set → Set
¬ A = A → ⊥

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

m≤n⇒m≤1+n : ∀ {m n} → m ≤ n → m ≤ suc n
m≤n⇒m≤1+n z≤n = z≤n
m≤n⇒m≤1+n (s≤s p) = s≤s (m≤n⇒m≤1+n p)

<⇒≤ : ∀ {m n} → m < n → m ≤ n
<⇒≤ (s≤s p) = m≤n⇒m≤1+n p

-- A version is never newer than itself: resubmitting it is stale.
<-irrefl : ∀ {n} → ¬ (n < n)
<-irrefl (s≤s p) = <-irrefl p

data _⊎_ (A B : Set) : Set where
  inj₁ : A → A ⊎ B
  inj₂ : B → A ⊎ B

-- Every incoming version is either newer than the current one or stale.
<-≤-connex : ∀ m n → (m < n) ⊎ (n ≤ m)
<-≤-connex m zero = inj₂ z≤n
<-≤-connex zero (suc n) = inj₁ (s≤s z≤n)
<-≤-connex (suc m) (suc n) with <-≤-connex m n
... | inj₁ m<n = inj₁ (s≤s m<n)
... | inj₂ n≤m = inj₂ (s≤s n≤m)

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q

cong : ∀ {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl

------------------------------------------------------------------------
-- Versions only move forward

record Snapshot : Set where
  constructor snapshot
  field
    text : ℕ     -- the accepted source, as an abstract identity
    version : ℕ  -- the version its client gave it

open Snapshot

-- A change replaces text and version together, and only when it is newer.
change : Snapshot → Snapshot → Snapshot
change (snapshot t v) (snapshot s w) with <-≤-connex w v
... | inj₁ w<v = snapshot t v
... | inj₂ v≤w = snapshot s w

-- A stale change, older or equal, leaves the previous snapshot untouched.
change-stale : ∀ new old → version new ≤ version old → change new old ≡ old
change-stale (snapshot t v) (snapshot s w) v≤w with <-≤-connex w v
... | inj₁ w<v = ⊥-elim (<-irrefl (≤-trans w<v v≤w))
... | inj₂ _ = refl

-- A newer change is accepted whole.
change-newer : ∀ new old → version old < version new → change new old ≡ new
change-newer (snapshot t v) (snapshot s w) w<v with <-≤-connex w v
... | inj₁ _ = refl
... | inj₂ v≤w = ⊥-elim (<-irrefl (≤-trans w<v v≤w))

change-monotone : ∀ new old → version old ≤ version (change new old)
change-monotone (snapshot t v) (snapshot s w) with <-≤-connex w v
... | inj₁ w<v = <⇒≤ w<v
... | inj₂ _ = ≤-refl

-- Changes arrive in any order; the document applies them one by one.
replay : List Snapshot → Snapshot → Snapshot
replay [] d = d
replay (c ∷ cs) d = replay cs (change c d)

-- Whatever arrives, the version never goes back.
replay-monotone : ∀ cs d → version d ≤ version (replay cs d)
replay-monotone [] d = ≤-refl
replay-monotone (c ∷ cs) d =
  ≤-trans (change-monotone c d) (replay-monotone cs (change c d))

------------------------------------------------------------------------
-- A cached result is reused only for the revision it was computed from

record Cell : Set where
  constructor cell
  field
    source : ℕ    -- the current text
    revision : ℕ  -- raised whenever the text really changes
    computed : ℕ  -- the revision the cached result was computed from
    result : ℕ    -- the cached result
    runs : ℕ      -- how often the checker has run

open Cell

-- Opening a document computes nothing.
fresh : ℕ → Cell
fresh src = cell src 1 0 0 0

-- Equal text keeps its revision, so everything cached stays usable.
set : ℕ → Cell → Cell
set new (cell src rev at res n) with src == new
... | true = cell src rev at res n
... | false = cell new (suc rev) at res n

-- A read runs the checker `f` only when the cache is out of date.
get : (ℕ → ℕ) → Cell → Cell
get f (cell src rev at res n) with at == rev
... | true = cell src rev at res n
... | false = cell src rev rev (f src) (suc n)

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

==-sound : ∀ m n → (m == n) ≡ true → m ≡ n
==-sound zero zero p = refl
==-sound (suc m) (suc n) p rewrite ==-sound m n p = refl

≤⇒≢suc : ∀ {m n} → m ≤ n → ¬ (m ≡ suc n)
≤⇒≢suc p refl = <-irrefl p

-- The cache never claims a future revision, and if it claims the current one
-- its result is the checker's answer for the current text.
record Valid (f : ℕ → ℕ) (c : Cell) : Set where
  constructor valid
  field
    behind : computed c ≤ revision c
    current : computed c ≡ revision c → result c ≡ f (source c)

fresh-valid : ∀ f src → Valid f (fresh src)
fresh-valid f src = valid z≤n (λ ())

-- An edit raises the revision past every cached one: no stale hit follows.
set-valid : ∀ f new c → Valid f c → Valid f (set new c)
set-valid f new (cell src rev at res n) (valid b cur) with src == new
... | true = valid b cur
... | false = valid (m≤n⇒m≤1+n b) (λ at≡ → ⊥-elim (≤⇒≢suc b at≡))

get-valid : ∀ f c → Valid f c → Valid f (get f c)
get-valid f (cell src rev at res n) v with at == rev
... | true = v
... | false = valid ≤-refl (λ _ → refl)

set-source : ∀ new c → source (set new c) ≡ new
set-source new (cell src rev at res n) with src == new in eq
... | true = ==-sound src new eq
... | false = refl

-- Every read returns what a fresh check of the current text returns.
get-fresh : ∀ f c → Valid f c → result (get f c) ≡ f (source c)
get-fresh f (cell src rev at res n) (valid b cur) with at == rev in eq
... | true = cur (==-sound at rev eq)
... | false = refl

-- So after an edit a read answers for the new text, never for the old one.
get-set : ∀ f new c → Valid f c → result (get f (set new c)) ≡ f new
get-set f new c v =
  trans (get-fresh f (set new c) (set-valid f new c v)) (cong f (set-source new c))

-- A second read reuses the first: the checker does not run again.
get-idem : ∀ f c → get f (get f c) ≡ get f c
get-idem f (cell src rev at res n) with at == rev in eq
... | true rewrite eq = refl
... | false rewrite ==-refl rev = refl

-- A change to equal text is no edit: the cell, and its cache, are unchanged.
set-same : ∀ c → set (source c) c ≡ c
set-same (cell src rev at res n) rewrite ==-refl src = refl

-- These laws model one document and one derived result with a pure checker.
-- They do not prove the dependency graph between stages, result backdating,
-- byte and identity limits, closing and reopening, or that the engine's
-- mutable stamps follow this model. It is not a refinement proof of the OxCaml
-- code; the executable cases compare edited results with fresh checks.
