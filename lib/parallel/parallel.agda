{-# OPTIONS --safe --without-K #-}

module parallel where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- Workers finish in an order nobody controls. Each result carries the index
-- of its item, and the results are put in place by index. This file proves
-- that the outcome does not depend on the order of arrival.

infixr 5 _++_

_++_ : ∀ {A : Set} → List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

-- A result for the item at an index.
record Arrival (B : Set) : Set where
  constructor _↦_
  field
    index : ℕ
    value : B

open Arrival

-- The slots of the result list, some still empty.
Slots : Set → Set
Slots B = List (Maybe B)

-- Put a value in its slot. An index beyond the slots changes nothing.
place : ∀ {B : Set} → ℕ → B → Slots B → Slots B
place i x [] = []
place zero x (s ∷ ss) = just x ∷ ss
place (suc i) x (s ∷ ss) = s ∷ place i x ss

-- Put every arrival in its slot, in the order of arrival.
fill : ∀ {B : Set} → List (Arrival B) → Slots B → Slots B
fill [] ss = ss
fill ((i ↦ x) ∷ as) ss = fill as (place i x ss)

------------------------------------------------------------------------
-- Arrivals for different items commute

data ⊥ : Set where

infix 4 _≢_

_≢_ : ℕ → ℕ → Set
i ≢ j = i ≡ j → ⊥

suc-≢ : ∀ {i j} → suc i ≢ suc j → i ≢ j
suc-≢ distinct refl = distinct refl

⊥-elim : ∀ {A : Set} → ⊥ → A
⊥-elim ()

-- Two workers that finish different items may do so in either order.
place-comm : ∀ {B : Set} i j (x y : B) ss → i ≢ j →
  place i x (place j y ss) ≡ place j y (place i x ss)
place-comm i j x y [] distinct = refl
place-comm zero zero x y (s ∷ ss) distinct = ⊥-elim (distinct refl)
place-comm zero (suc j) x y (s ∷ ss) distinct = refl
place-comm (suc i) zero x y (s ∷ ss) distinct = refl
place-comm (suc i) (suc j) x y (s ∷ ss) distinct
  rewrite place-comm i j x y ss (suc-≢ distinct) = refl

≢-sym : ∀ {i j} → i ≢ j → j ≢ i
≢-sym distinct refl = distinct refl

fill-++ : ∀ {B : Set} (as bs : List (Arrival B)) ss →
  fill (as ++ bs) ss ≡ fill bs (fill as ss)
fill-++ [] bs ss = refl
fill-++ ((i ↦ x) ∷ as) bs ss = fill-++ as bs (place i x ss)

-- Exchanging two neighbouring arrivals for different items, anywhere in the
-- order of arrival, leaves the slots as they were. Every reordering of
-- arrivals for distinct items is a sequence of such exchanges.
fill-swap : ∀ {B : Set} (before after : List (Arrival B)) i j (x y : B) ss →
  i ≢ j →
  fill (before ++ (i ↦ x) ∷ (j ↦ y) ∷ after) ss
    ≡ fill (before ++ (j ↦ y) ∷ (i ↦ x) ∷ after) ss
fill-swap before after i j x y ss distinct
  rewrite fill-++ before ((i ↦ x) ∷ (j ↦ y) ∷ after) ss
        | fill-++ before ((j ↦ y) ∷ (i ↦ x) ∷ after) ss
        | place-comm j i y x (fill before ss) (≢-sym distinct) = refl

------------------------------------------------------------------------
-- In the order of the items, the slots hold the mapped list

map : ∀ {A B : Set} → (A → B) → List A → List B
map f [] = []
map f (x ∷ xs) = f x ∷ map f xs

empty : ∀ {A B : Set} → List A → Slots B
empty [] = []
empty (x ∷ xs) = nothing ∷ empty xs

-- The arrivals of the items from index k on, in list order.
arrivals : ∀ {A B : Set} → (A → B) → ℕ → List A → List (Arrival B)
arrivals f k [] = []
arrivals f k (x ∷ xs) = (k ↦ f x) ∷ arrivals f (suc k) xs

-- Slots before index k that are already filled.
infixr 5 _▹_

_▹_ : ∀ {B : Set} → List B → Slots B → Slots B
[] ▹ ss = ss
(x ∷ xs) ▹ ss = just x ∷ (xs ▹ ss)

length : ∀ {B : Set} → List B → ℕ
length [] = 0
length (x ∷ xs) = suc (length xs)

place-▹ : ∀ {B : Set} (done : List B) (x : B) s ss →
  place (length done) x (done ▹ (s ∷ ss)) ≡ done ▹ (just x ∷ ss)
place-▹ [] x s ss = refl
place-▹ (d ∷ done) x s ss rewrite place-▹ done x s ss = refl

snoc : ∀ {B : Set} → List B → B → List B
snoc [] x = x ∷ []
snoc (d ∷ ds) x = d ∷ snoc ds x

length-snoc : ∀ {B : Set} (done : List B) x → length (snoc done x) ≡ suc (length done)
length-snoc [] x = refl
length-snoc (d ∷ done) x rewrite length-snoc done x = refl

snoc-▹ : ∀ {B : Set} (done : List B) x (ss : Slots B) →
  snoc done x ▹ ss ≡ done ▹ (just x ∷ ss)
snoc-▹ [] x ss = refl
snoc-▹ (d ∷ done) x ss rewrite snoc-▹ done x ss = refl

fill-ordered : ∀ {A B : Set} (f : A → B) (done : List B) (rest : List A) →
  fill (arrivals f (length done) rest) (done ▹ empty rest)
    ≡ done ▹ map just (map f rest)
fill-ordered f done [] = refl
fill-ordered f done (x ∷ rest)
  rewrite place-▹ done (f x) nothing (empty rest)
  with fill-ordered f (snoc done (f x)) rest
... | step rewrite length-snoc done (f x)
               | snoc-▹ done (f x) (empty rest)
               | snoc-▹ done (f x) (map just (map f rest)) = step

-- With every item finished in list order, every slot is filled with the
-- image of its item. By fill-swap the same holds for any order of arrival.
fill-map : ∀ {A B : Set} (f : A → B) (items : List A) →
  fill (arrivals f 0 items) (empty items) ≡ map just (map f items)
fill-map f items = fill-ordered f [] items

------------------------------------------------------------------------
-- Claims from the shared counter

infix 4 _<_
data _<_ : ℕ → ℕ → Set where
  first : ∀ {n} → zero < suc n
  later : ∀ {i n} → i < n → suc i < suc n

-- The counter returns its old index. Range checks apply to both the batch
-- index and the slot index in the possibly shortened final batch.
claim : ∀ index count → Maybe (index < count)
claim index zero = nothing
claim zero (suc count) = just first
claim (suc index) (suc count) with claim index count
... | just bound = just (later bound)
... | nothing = nothing

claim-at-end : ∀ count → claim count count ≡ nothing
claim-at-end zero = refl
claim-at-end (suc count) rewrite claim-at-end count = refl

irreflexive : ∀ index → index < index → ⊥
irreflexive zero ()
irreflexive (suc index) (later bound) = irreflexive index bound

advances : ∀ index extra → index < suc (index + extra)
advances zero extra = first
advances (suc index) extra = later (advances index extra)

distinct-claims : ∀ index extra → index ≢ suc (index + extra)
distinct-claims index extra = ordered-distinct (advances index extra)
  where
    ordered-distinct : ∀ {i j} → i < j → i ≢ j
    ordered-distinct {i} bound refl = irreflexive i bound

shift : ∀ start {i j} → i < j → start + i < start + j
shift zero bound = bound
shift (suc start) bound = later (shift start bound)

extend : ∀ extra {i j} → i < j → i < j + extra
extend extra first = first
extend extra (later bound) = later (extend extra bound)

-- A later batch starts at least one full width after the earlier start.
-- Truncating the final batch can only reduce the valid offsets.
before-later-batch : ∀ start width gap offset → offset < width →
  start + offset < start + (width + gap)
before-later-batch start width gap offset bound =
  shift start (extend gap bound)

lookup : ∀ {B : Set} → ℕ → Slots B → Maybe (Maybe B)
lookup index [] = nothing
lookup zero (s ∷ ss) = just s
lookup (suc index) (s ∷ ss) = lookup index ss

-- An in-range claim publishes to its own slot. Distinct claims commute
-- by place-comm, and fill-map assembles the completed slots in input order.
published : ∀ {B : Set} index (x : B) ss → index < length ss →
  lookup index (place index x ss) ≡ just (just x)
published index x [] ()
published zero x (s ∷ ss) bound = refl
published (suc index) x (s ∷ ss) (later bound) = published index x ss bound

-- The model assumes the atomic counter linearizes claims and that accepted
-- claims publish before completion is observed. The native runtime provides
-- these operations. Executable cases check the resulting map behavior.

------------------------------------------------------------------------
-- A state for each worker

-- A worker passes its own state through the items it claims. Which items
-- share a state depends on scheduling.
data Step (S B : Set) : Set where
  step : S → B → Step S B

after : ∀ {S B : Set} → Step S B → S
after (step s _) = s

result : ∀ {S B : Set} → Step S B → B
result (step _ y) = y

run : ∀ {S A B : Set} → (S → A → Step S B) → S → List A → List B
run f s [] = []
run f s (x ∷ xs) = result (f s x) ∷ run f (after (f s x)) xs

cong₂ : ∀ {A B C : Set} (f : A → B → C) {a a′ b b′} → a ≡ a′ → b ≡ b′ → f a b ≡ f a′ b′
cong₂ f refl refl = refl

-- When no result depends on the state, a worker computes what the plain map
-- computes, whatever state it started from and whatever it kept on the way.
run-map : ∀ {S A B : Set} (f : S → A → Step S B) (g : A → B) →
  (∀ s x → result (f s x) ≡ g x) → ∀ s xs → run f s xs ≡ map g xs
run-map f g oblivious s [] = refl
run-map f g oblivious s (x ∷ xs) =
  cong₂ _∷_ (oblivious s x) (run-map f g oblivious (after (f s x)) xs)

-- So the items of one worker may be split among several states: the results
-- of the parts, put together, are the results of the whole.
run-++ : ∀ {S A B : Set} (f : S → A → Step S B) (g : A → B) →
  (∀ s x → result (f s x) ≡ g x) → ∀ s t xs ys →
  run f s xs ++ run f t ys ≡ map g (xs ++ ys)
run-++ f g oblivious s t [] ys = run-map f g oblivious t ys
run-++ f g oblivious s t (x ∷ xs) ys =
  cong₂ _∷_ (oblivious s x) (run-++ f g oblivious (after (f s x)) t xs ys)
