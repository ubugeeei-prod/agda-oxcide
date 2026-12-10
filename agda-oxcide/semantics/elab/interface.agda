{-# OPTIONS --safe --without-K #-}

module interface where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Nat using (zero; suc; _+_; _-_; _==_) renaming (Nat to ℕ)

infixr 6 _∧_

_∧_ : Bool → Bool → Bool
true ∧ b = b
false ∧ b = false

cong : ∀ {A B : Set} (f : A → B) {a b} → a ≡ b → f a ≡ f b
cong f refl = refl

cong₂ : ∀ {A B C : Set} (f : A → B → C) {a a′ b b′} → a ≡ a′ → b ≡ b′ → f a b ≡ f a′ b′
cong₂ f refl refl = refl

==-sound : ∀ m n → (m == n) ≡ true → m ≡ n
==-sound zero zero same = refl
==-sound (suc m) (suc n) same = cong suc (==-sound m n same)

-- A builtin is bound to a definition or to nothing.
same : Maybe ℕ → Maybe ℕ → Bool
same nothing nothing = true
same (just m) (just n) = m == n
same nothing (just _) = false
same (just _) nothing = false

same-sound : ∀ a b → same a b ≡ true → a ≡ b
same-sound nothing nothing agree = refl
same-sound (just m) (just n) agree = cong just (==-sound m n agree)

-- The session answers every lookup of a builtin. The module being checked
-- also has the answers that its own imports give.
Answers : Set
Answers = ℕ → Maybe ℕ

-- What a check saw, and whether every answer was the one its imports give.
data Seen : Set where
  seen : (reusable : Bool) (answers : List (Maybe ℕ)) → Seen

reusable : Seen → Bool
reusable (seen flag _) = flag

answers : Seen → List (Maybe ℕ)
answers (seen _ found) = found

look : Maybe ℕ → Maybe ℕ → Seen → Seen
look session own (seen flag found) = seen (same session own ∧ flag) (session ∷ found)

check : (session view : Answers) → List ℕ → Seen
check session view [] = seen true []
check session view (name ∷ names) = look (session name) (view name) (check session view names)

map : ∀ {A B : Set} → (A → B) → List A → List B
map f [] = []
map f (x ∷ xs) = f x ∷ map f xs

∧-left : ∀ a b → a ∧ b ≡ true → a ≡ true
∧-left true b both = refl

∧-right : ∀ a b → a ∧ b ≡ true → b ≡ true
∧-right true b both = both

look-own : ∀ session own before rest →
  (reusable before ≡ true → answers before ≡ rest) →
  reusable (look session own before) ≡ true →
  answers (look session own before) ≡ own ∷ rest
look-own session own (seen flag found) rest earlier both =
  cong₂ _∷_
    (same-sound session own (∧-left (same session own) flag both))
    (earlier (∧-right (same session own) flag both))

-- A check that stayed reusable saw exactly what its own imports answer. What
-- the session held beyond them made no difference to it.
reusable-sees-own : ∀ session view names → reusable (check session view names) ≡ true →
  answers (check session view names) ≡ map view names
reusable-sees-own session view [] flag = refl
reusable-sees-own session view (name ∷ names) flag =
  look-own (session name) (view name) (check session view names) (map view names)
    (reusable-sees-own session view names) flag

-- So two sessions that a reusable check cannot tell apart give it the same
-- answers: the check is a function of its imports.
trans : ∀ {A : Set} {a b c : A} → a ≡ b → b ≡ c → a ≡ c
trans refl same′ = same′

sym : ∀ {A : Set} {a b : A} → a ≡ b → b ≡ a
sym refl = refl

same-answers : ∀ first second view names →
  reusable (check first view names) ≡ true → reusable (check second view names) ≡ true →
  answers (check first view names) ≡ answers (check second view names)
same-answers first second view names here there =
  trans (reusable-sees-own first view names here)
    (sym (reusable-sees-own second view names there))

-- One lookup that the imports answer otherwise ends reuse for good.
look-stays : ∀ session own before → reusable before ≡ false →
  reusable (look session own before) ≡ false
look-stays session own (seen false found) refl = ∧-false (same session own)
  where
  ∧-false : ∀ a → a ∧ false ≡ false
  ∧-false true = refl
  ∧-false false = refl

-- The steps of a module are those of its whole check without the steps that
-- checking its imports took.
data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {m} → zero ≤ m
  s≤s : ∀ {k m} → k ≤ m → suc k ≤ suc m

cost : (steps nested : ℕ) → ℕ
cost steps nested = steps - nested

own-and-nested : ∀ nested steps → nested ≤ steps → nested + cost steps nested ≡ steps
own-and-nested zero steps z≤n = refl
own-and-nested (suc nested) (suc steps) (s≤s within) = cong suc (own-and-nested nested steps within)
