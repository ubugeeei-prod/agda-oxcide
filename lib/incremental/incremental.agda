{-# OPTIONS --safe --without-K #-}

module incremental where

open import Agda.Builtin.Nat using (zero; suc; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A query cell caches a result together with the revision at which that
-- result last changed. A dependent remembers the stamp it saw and runs again
-- only if the stamp has moved. The laws below say why that is enough.

data ⊥ : Set where

⊥-elim : ∀ {A : Set} → ⊥ → A
⊥-elim ()

infix 4 _≢_

_≢_ : ℕ → ℕ → Set
m ≢ n = m ≡ n → ⊥

infixr 6 _∧_

_∧_ : Bool → Bool → Bool
true ∧ b = b
false ∧ b = false

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q

cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
cong f refl = refl

cong₂ : ∀ {A B C : Set} (f : A → B → C) {x y u v} →
  x ≡ y → u ≡ v → f x u ≡ f y v
cong₂ f refl refl = refl

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

==-sound : ∀ m n → (m == n) ≡ true → m ≡ n
==-sound zero zero p = refl
==-sound (suc m) (suc n) p = cong suc (==-sound m n p)

map : ∀ {A B : Set} → (A → B) → List A → List B
map f [] = []
map f (x ∷ xs) = f x ∷ map f xs

------------------------------------------------------------------------
-- Cells and dependencies

record Cell : Set where
  constructor cell
  field
    value : ℕ -- the cached result
    changed : ℕ -- the revision of its last change

open Cell

-- A recomputed result is compared with the cached one before it is stored.
-- An equal result keeps the old cell; a different one is stamped with the
-- current revision.
publish : (revision : ℕ) (previous : Cell) (result : ℕ) → Cell
publish r c n with n == value c
... | true = c
... | false = cell n r

-- One recorded dependency: the cell as the dependent last read it, and the
-- cell now. The engine keeps only the stamp of the first; its value is here
-- to state what the stamp stands for.
record Edge : Set where
  constructor edge
  field
    seen now : Cell

open Edge

unchanged : Edge → Bool
unchanged e = changed (now e) == changed (seen e)

all-unchanged : List Edge → Bool
all-unchanged [] = true
all-unchanged (e ∷ es) = unchanged e ∧ all-unchanged es

-- The stamp protocol for one dependency: equal stamps, equal values.
Faithful : Edge → Set
Faithful e =
  changed (now e) ≡ changed (seen e) → value (now e) ≡ value (seen e)

data All (P : Edge → Set) : List Edge → Set where
  ∅ : All P []
  _▸_ : ∀ {e es} → P e → All P es → All P (e ∷ es)

------------------------------------------------------------------------
-- Publishing a result

-- Readers always see the new result: backdating is invisible in values.
publish-value : ∀ r c n → value (publish r c n) ≡ n
publish-value r c n with n == value c in same
... | true = sym (==-sound n (value c) same)
... | false = refl

-- Backdating: recomputing to an equal result leaves value and stamp alone.
publish-backdates : ∀ r c → publish r c (value c) ≡ c
publish-backdates r c rewrite ==-refl (value c) = refl

-- Publishing keeps the protocol: a stamp that did not move means the value
-- did not move. This needs the old stamp to differ from the revision now
-- running, because a cell is recomputed at most once per revision.
publish-faithful : ∀ r v s n → s ≢ r →
  Faithful (edge (cell v s) (publish r (cell v s) n))
publish-faithful r v s n older same with n == v
... | true = refl
... | false = ⊥-elim (older (sym same))

-- A dependency that was not touched keeps it trivially.
untouched-faithful : ∀ c → Faithful (edge c c)
untouched-faithful c same = refl

------------------------------------------------------------------------
-- Validating a dependent

-- When every stamp is where the dependent left it, every value is too …
unchanged-values : ∀ es → All Faithful es → all-unchanged es ≡ true →
  map (λ e → value (now e)) es ≡ map (λ e → value (seen e)) es
unchanged-values [] ∅ p = refl
unchanged-values (e ∷ es) (faithful ▸ rest) p with unchanged e in same
... | true =
  cong₂ _∷_ (faithful (==-sound _ _ same)) (unchanged-values es rest p)

-- … so the cached result is the one a recomputation would produce, for any
-- pure function of the dependencies. Skipping the recomputation is sound.
reuse-correct : ∀ (f : List ℕ → ℕ) es cached → All Faithful es →
  all-unchanged es ≡ true →
  cached ≡ f (map (λ e → value (seen e)) es) →
  cached ≡ f (map (λ e → value (now e)) es)
reuse-correct f es cached faithful p correct =
  trans correct (sym (cong f (unchanged-values es faithful p)))

-- Early cutoff: if every dependency was recomputed but came out equal, the
-- dependent validates as unchanged and does not run.
republish : ℕ → Cell → Edge
republish r c = edge c (publish r c (value c))

republish-unchanged : ∀ r c → unchanged (republish r c) ≡ true
republish-unchanged r c =
  trans (cong (λ d → changed d == changed c) (publish-backdates r c))
    (==-refl (changed c))

cutoff : ∀ r cs → all-unchanged (map (republish r) cs) ≡ true
cutoff r [] = refl
cutoff r (c ∷ cs) rewrite republish-unchanged r c = cutoff r cs

-- The membership memo may record the same dependency twice. A repeated edge
-- does not change the verdict.
duplicate-safe : ∀ e es → all-unchanged (e ∷ e ∷ es) ≡ all-unchanged (e ∷ es)
duplicate-safe e es with unchanged e
... | true = refl
... | false = refl

------------------------------------------------------------------------
-- Budgets

-- A chain of derived queries that ends in a cached answer. Each visit costs
-- one step and each unverified derived query one level of depth.
data Path : Set where
  answer : ℕ → Path
  follow : Path → Path

evaluate : Path → ℕ
evaluate (answer n) = n
evaluate (follow p) = evaluate p

bounded : (steps depth : ℕ) → Path → Maybe ℕ
bounded zero d p = nothing
bounded (suc s) d (answer n) = just n
bounded (suc s) zero (follow p) = nothing
bounded (suc s) (suc d) (follow p) = bounded s d p

-- A budget can refuse an answer but cannot change it …
bounded-sound : ∀ s d p {n} → bounded s d p ≡ just n → n ≡ evaluate p
bounded-sound (suc s) d (answer n) refl = refl
bounded-sound (suc s) (suc d) (follow p) q = bounded-sound s d p q

-- … and without depth no derived query is entered, whatever the step budget.
bounded-no-depth : ∀ s p → bounded s zero (follow p) ≡ nothing
bounded-no-depth zero p = refl
bounded-no-depth (suc s) p = refl

-- These are the two inductive steps of the engine's argument: one publish
-- and one validation. The model does not prove that the recursive refresh
-- keeps every edge of a whole graph faithful across many revisions, and it
-- takes "recomputed at most once per revision" as the hypothesis s ≢ r.
-- Dependency capture, dynamic dependency sets, cycles, exceptions, and the
-- mutable cells of the OxCaml engine are covered by its tests only. This is
-- not a refinement proof of that code.
