{-# OPTIONS --safe --without-K #-}

module sync where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)

-- A snapshot is a text at a version. A change message carries a version and
-- any number of full texts; only the last text counts, and a message whose
-- version is not newer than the snapshot's is ignored. Texts are modelled by
-- numbers: only their identity matters.

infix 5 _at_

record Snapshot : Set where
  constructor _at_
  field
    text : ℕ
    version : ℕ

open Snapshot

data Change : Set where
  change : (version : ℕ) (texts : List ℕ) → Change

infix 4 _<ᵇ_

_<ᵇ_ : ℕ → ℕ → Bool
m <ᵇ zero = false
zero <ᵇ suc n = true
suc m <ᵇ suc n = m <ᵇ n

-- The text a batch leaves: its last text, or the old one when it is empty.
latest : ℕ → List ℕ → ℕ
latest old [] = old
latest old (t ∷ ts) = latest t ts

accept : Bool → Snapshot → Change → Snapshot
accept true (t at v) (change v′ ts) = latest t ts at v′
accept false s c = s

apply : Snapshot → Change → Snapshot
apply (t at v) (change v′ ts) = accept (v <ᵇ v′) (t at v) (change v′ ts)

run : Snapshot → List Change → Snapshot
run s [] = s
run s (c ∷ cs) = run (apply s c) cs

------------------------------------------------------------------------
-- The last text of a batch wins

infixr 5 _++_

_++_ : List ℕ → List ℕ → List ℕ
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

latest-last : ∀ old ts t → latest old (ts ++ t ∷ []) ≡ t
latest-last old [] t = refl
latest-last old (u ∷ ts) t = latest-last u ts t

------------------------------------------------------------------------
-- Versions never go back

infix 4 _≤_

data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

≤-refl : ∀ n → n ≤ n
≤-refl zero = z≤n
≤-refl (suc n) = s≤s (≤-refl n)

≤-trans : ∀ {l m n} → l ≤ m → m ≤ n → l ≤ n
≤-trans z≤n q = z≤n
≤-trans (s≤s p) (s≤s q) = s≤s (≤-trans p q)

≤-step : ∀ {m n} → m ≤ n → m ≤ suc n
≤-step z≤n = z≤n
≤-step (s≤s p) = s≤s (≤-step p)

<ᵇ⇒≤ : ∀ m n → (m <ᵇ n) ≡ true → m ≤ n
<ᵇ⇒≤ zero (suc n) p = z≤n
<ᵇ⇒≤ (suc m) (suc n) p = s≤s (<ᵇ⇒≤ m n p)

apply-monotone : ∀ s c → version s ≤ version (apply s c)
apply-monotone (t at v) (change v′ ts) with v <ᵇ v′ in newer
... | true = <ᵇ⇒≤ v v′ newer
... | false = ≤-refl v

run-monotone : ∀ s cs → version s ≤ version (run s cs)
run-monotone s [] = ≤-refl (version s)
run-monotone s (c ∷ cs) =
  ≤-trans (apply-monotone s c) (run-monotone (apply s c) cs)

------------------------------------------------------------------------
-- Stale and repeated messages change nothing

-- A message that is not newer leaves the snapshot exactly as it was: an old
-- message that arrives late cannot rewind the text.
stale : ∀ t v v′ ts → (v <ᵇ v′) ≡ false → apply (t at v) (change v′ ts) ≡ t at v
stale t v v′ ts older rewrite older = refl

<ᵇ-irrefl : ∀ n → (n <ᵇ n) ≡ false
<ᵇ-irrefl zero = refl
<ᵇ-irrefl (suc n) = <ᵇ-irrefl n

-- Delivering a message twice is the same as delivering it once.
replay : ∀ s c → apply (apply s c) c ≡ apply s c
replay (t at v) (change v′ ts) with v <ᵇ v′ in newer
... | true rewrite <ᵇ-irrefl v′ = refl
... | false rewrite newer = refl

-- That an unusable change closes the document, and that diagnostics are
-- published for the version they were computed from, are covered by the
-- executable cases.

-- An edit consumes the source produced by the previous event. Range
-- resolution is abstract here and can fail before the batch is committed.
data Edit : Set where
  whole : List ℕ → Edit
  range : (List ℕ → Maybe (List ℕ)) → Edit

edit : Edit → List ℕ → Maybe (List ℕ)
edit (whole text) _ = just text
edit (range resolve) text = resolve text

batch : List ℕ → List Edit → Maybe (List ℕ)
batch text [] = just text
batch text (event ∷ rest) with edit event text
... | just next = batch next rest
... | nothing = nothing

whole-resets : ∀ before replacement rest →
  batch before (whole replacement ∷ rest) ≡ batch replacement rest
whole-resets before replacement rest = refl

range-reads-current : ∀ before next resolve rest →
  resolve before ≡ just next →
  batch before (range resolve ∷ rest) ≡ batch next rest
range-reads-current before next resolve rest ok rewrite ok = refl

failed-range-withholds-batch : ∀ text resolve rest →
  resolve text ≡ nothing → batch text (range resolve ∷ rest) ≡ nothing
failed-range-withholds-batch text resolve rest bad rewrite bad = refl
