{-# OPTIONS --safe --without-K #-}

module cover where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)

private
  variable
    n : ℕ
    A : Set

infixr 6 _∧_
infixr 5 _∨_ _∪_ _◂_
infix 4 _≤_ _<_

_∧_ _∨_ : Bool → Bool → Bool
true ∧ b = b
false ∧ b = false
true ∨ b = true
false ∨ b = b

not : Bool → Bool
not true = false
not false = true

cong : ∀ {A B : Set} (f : A → B) {a b} → a ≡ b → f a ≡ f b
cong f refl = refl

cong₂ : ∀ {A B C : Set} (f : A → B → C) {a a′ b b′} → a ≡ a′ → b ≡ b′ → f a b ≡ f a′ b′
cong₂ f refl refl = refl

-- A source with n points records one flag for each of them.
data Point : ℕ → Set where
  first : Point (suc n)
  next : Point n → Point (suc n)

data Hits : ℕ → Set where
  none : Hits zero
  _◂_ : Bool → Hits n → Hits (suc n)

reached : Point n → Hits n → Bool
reached first (b ◂ _) = b
reached (next i) (_ ◂ h) = reached i h

hit : Point n → Hits n → Hits n
hit first (_ ◂ h) = true ◂ h
hit (next i) (b ◂ h) = b ◂ hit i h

hit-reaches : ∀ (i : Point n) h → reached i (hit i h) ≡ true
hit-reaches first (b ◂ h) = refl
hit-reaches (next i) (b ◂ h) = hit-reaches i h

-- A flag is only ever set, so domains may write the record in any order.
hit-keeps : ∀ (i j : Point n) h → reached j h ≡ true → reached j (hit i h) ≡ true
hit-keeps first first (b ◂ h) was = refl
hit-keeps first (next j) (b ◂ h) was = was
hit-keeps (next i) first (b ◂ h) was = was
hit-keeps (next i) (next j) (b ◂ h) was = hit-keeps i j h was

hit-idempotent : ∀ (i : Point n) h → hit i (hit i h) ≡ hit i h
hit-idempotent first (b ◂ h) = refl
hit-idempotent (next i) (b ◂ h) = cong (b ◂_) (hit-idempotent i h)

-- Every process appends its own record; a report joins them.
_∪_ : Hits n → Hits n → Hits n
none ∪ none = none
(a ◂ h) ∪ (b ◂ k) = (a ∨ b) ◂ (h ∪ k)

∨-comm : ∀ a b → a ∨ b ≡ b ∨ a
∨-comm true true = refl
∨-comm true false = refl
∨-comm false true = refl
∨-comm false false = refl

∨-assoc : ∀ a b c → (a ∨ b) ∨ c ≡ a ∨ (b ∨ c)
∨-assoc true b c = refl
∨-assoc false b c = refl

∨-idem : ∀ a → a ∨ a ≡ a
∨-idem true = refl
∨-idem false = refl

-- The order and the number of the records joined do not change the report.
∪-comm : ∀ (h k : Hits n) → h ∪ k ≡ k ∪ h
∪-comm none none = refl
∪-comm (a ◂ h) (b ◂ k) = cong₂ _◂_ (∨-comm a b) (∪-comm h k)

∪-assoc : ∀ (h k l : Hits n) → (h ∪ k) ∪ l ≡ h ∪ (k ∪ l)
∪-assoc none none none = refl
∪-assoc (a ◂ h) (b ◂ k) (c ◂ l) = cong₂ _◂_ (∨-assoc a b c) (∪-assoc h k l)

∪-idem : ∀ (h : Hits n) → h ∪ h ≡ h
∪-idem none = refl
∪-idem (a ◂ h) = cong₂ _◂_ (∨-idem a) (∪-idem h)

reached-∪ : ∀ (i : Point n) h k → reached i (h ∪ k) ≡ reached i h ∨ reached i k
reached-∪ first (a ◂ h) (b ◂ k) = refl
reached-∪ (next i) (a ◂ h) (b ◂ k) = reached-∪ i h k

-- Running a wrapped expression gives its value and the record afterwards.
data Ran (A : Set) (n : ℕ) : Set where
  ran : A → Hits n → Ran A n

value : Ran A n → A
value (ran a _) = a

marks : Ran A n → Hits n
marks (ran _ h) = h

-- (hit; e)
region : Point n → A → Hits n → Ran A n
region i e h = ran e (hit i h)

region-value : ∀ (i : Point n) (e : A) h → value (region i e h) ≡ e
region-value i e h = refl

region-marks : ∀ (i : Point n) (e : A) h → reached i (marks (region i e h)) ≡ true
region-marks i e h = hit-reaches i h

-- if c then (hit; a) else (hit): one of the two arms is marked.
decide : (i j : Point n) → Bool → Hits n → Hits n
decide i j true h = hit i h
decide i j false h = hit j h

decide-then : ∀ (i j : Point n) h → reached i (decide i j true h) ≡ true
decide-then i j h = hit-reaches i h

decide-else : ∀ (i j : Point n) h → reached j (decide i j false h) ≡ true
decide-else i j h = hit-reaches j h

-- (if l then true else (hit; false))
left-false : Point n → Bool → Hits n → Ran Bool n
left-false i true h = ran true h
left-false i false h = ran false (hit i h)

-- (if l then (hit; true) else false)
left-true : Point n → Bool → Hits n → Ran Bool n
left-true i true h = ran true (hit i h)
left-true i false h = ran false h

left-false-value : ∀ (i : Point n) l h → value (left-false i l h) ≡ l
left-false-value i true h = refl
left-false-value i false h = refl

left-true-value : ∀ (i : Point n) l h → value (left-true i l h) ≡ l
left-true-value i true h = refl
left-true-value i false h = refl

-- The right operand of && runs after a true left one, and of || after a false one.
after-true after-false : (Hits n → Ran Bool n) → Ran Bool n → Ran Bool n
after-true right (ran true h) = right h
after-true right (ran false h) = ran false h
after-false right (ran true h) = ran true h
after-false right (ran false h) = right h

-- (if l then true else (hit i; false)) && (hit j; r)
conjunction : (i j : Point n) → Bool → Bool → Hits n → Ran Bool n
conjunction i j l r h = after-true (region j r) (left-false i l h)

-- (if l then (hit i; true) else false) || (hit j; r)
disjunction : (i j : Point n) → Bool → Bool → Hits n → Ran Bool n
disjunction i j l r h = after-false (region j r) (left-true i l h)

conjunction-value : ∀ (i j : Point n) l r h → value (conjunction i j l r h) ≡ l ∧ r
conjunction-value i j true r h = refl
conjunction-value i j false r h = refl

disjunction-value : ∀ (i j : Point n) l r h → value (disjunction i j l r h) ≡ l ∨ r
disjunction-value i j true r h = refl
disjunction-value i j false r h = refl

-- Each run of an operator marks the one outcome that it took.
conjunction-right : ∀ (i j : Point n) r h → marks (conjunction i j true r h) ≡ hit j h
conjunction-right i j r h = refl

conjunction-left : ∀ (i j : Point n) r h → marks (conjunction i j false r h) ≡ hit i h
conjunction-left i j r h = refl

disjunction-left : ∀ (i j : Point n) r h → marks (disjunction i j true r h) ≡ hit i h
disjunction-left i j r h = refl

disjunction-right : ∀ (i j : Point n) r h → marks (disjunction i j false r h) ≡ hit j h
disjunction-right i j r h = refl

-- A line is run by a region. Whether each region around the line was wrapped
-- is listed from the innermost outwards; the line belongs to the first one.
owner : List Bool → ℕ
owner [] = zero
owner (true ∷ _) = zero
owner (false ∷ regions) = suc (owner regions)

at : List Bool → ℕ → Bool
at [] _ = false
at (b ∷ _) zero = b
at (_ ∷ bs) (suc d) = at bs d

data Wrapped : List Bool → Set where
  here : ∀ {regions} → Wrapped (true ∷ regions)
  there : ∀ {b regions} → Wrapped regions → Wrapped (b ∷ regions)

data _<_ : ℕ → ℕ → Set where
  z<s : ∀ {m} → zero < suc m
  s<s : ∀ {k m} → k < m → suc k < suc m

owner-wrapped : ∀ regions → Wrapped regions → at regions (owner regions) ≡ true
owner-wrapped (true ∷ regions) _ = refl
owner-wrapped (false ∷ regions) (there inner) = owner-wrapped regions inner

owner-nearest : ∀ regions d → d < owner regions → at regions d ≡ false
owner-nearest (false ∷ regions) zero z<s = refl
owner-nearest (false ∷ regions) (suc d) (s<s inside) = owner-nearest regions d inside

-- A report counts the lines whose region was reached.
data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {m} → zero ≤ m
  s≤s : ∀ {k m} → k ≤ m → suc k ≤ suc m

bump : Bool → ℕ → ℕ
bump true k = suc k
bump false k = k

count : (A → Bool) → List A → ℕ
count p [] = zero
count p (x ∷ xs) = bump (p x) (count p xs)

length : List A → ℕ
length [] = zero
length (_ ∷ xs) = suc (length xs)

≤-step : ∀ {k m} → k ≤ m → k ≤ suc m
≤-step z≤n = z≤n
≤-step (s≤s le) = s≤s (≤-step le)

bump-≤ : ∀ b {k m} → k ≤ m → bump b k ≤ suc m
bump-≤ true le = s≤s le
bump-≤ false le = ≤-step le

count-≤-length : ∀ (p : A → Bool) xs → count p xs ≤ length xs
count-≤-length p [] = z≤n
count-≤-length p (x ∷ xs) = bump-≤ (p x) (count-≤-length p xs)

+-suc : ∀ k m → k + suc m ≡ suc (k + m)
+-suc zero m = refl
+-suc (suc k) m = cong suc (+-suc k m)

bump-split : ∀ b k m → bump b k + bump (not b) m ≡ suc (k + m)
bump-split true k m = refl
bump-split false k m = +-suc k m

trans : ∀ {A : Set} {a b c : A} → a ≡ b → b ≡ c → a ≡ c
trans refl same = same

-- Every counted line is either reached or reported as missed.
hit-or-missed : ∀ (p : A → Bool) xs → count p xs + count (λ x → not (p x)) xs ≡ length xs
hit-or-missed p [] = refl
hit-or-missed p (x ∷ xs) =
  trans
    (bump-split (p x) (count p xs) (count (λ x → not (p x)) xs))
    (cong suc (hit-or-missed p xs))
