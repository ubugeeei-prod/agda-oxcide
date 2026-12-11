{-# OPTIONS --safe --without-K #-}

module context where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

private
  variable
    A : Set

-- A context is a list of slots. Matching on a variable does not rewrite the
-- terms that mention it: it gives the variable's slot a definition.

size : List A → ℕ
size [] = 0
size (_ ∷ xs) = suc (size xs)

infix 5 _⟨_⟩

_⟨_⟩ : List A → ℕ → Maybe A
[] ⟨ i ⟩ = nothing
(x ∷ xs) ⟨ zero ⟩ = just x
(x ∷ xs) ⟨ suc i ⟩ = xs ⟨ i ⟩

-- Give slot i the definition v.
_[_≔_] : List A → ℕ → A → List A
[] [ i ≔ v ] = []
(x ∷ xs) [ zero ≔ v ] = v ∷ xs
(x ∷ xs) [ suc i ≔ v ] = x ∷ xs [ i ≔ v ]

-- Refinement never adds or removes a slot, so the layout that case trees
-- rely on is unchanged.
size-≔ : ∀ (Γ : List A) i v → size (Γ [ i ≔ v ]) ≡ size Γ
size-≔ [] i v = refl
size-≔ (x ∷ Γ) zero v = refl
size-≔ (x ∷ Γ) (suc i) v rewrite size-≔ Γ i v = refl

-- The refined slot has its definition …
defined : ∀ (Γ : List A) i v x → Γ ⟨ i ⟩ ≡ just x → Γ [ i ≔ v ] ⟨ i ⟩ ≡ just v
defined (x ∷ Γ) zero v y p = refl
defined (x ∷ Γ) (suc i) v y p = defined Γ i v y p

data _≢ⁿ_ : ℕ → ℕ → Set where
  z≢s : ∀ {n} → zero ≢ⁿ suc n
  s≢z : ∀ {n} → suc n ≢ⁿ zero
  s≢s : ∀ {m n} → m ≢ⁿ n → suc m ≢ⁿ suc n

-- … and every other slot is untouched.
frame : ∀ (Γ : List A) i j v → i ≢ⁿ j → Γ [ i ≔ v ] ⟨ j ⟩ ≡ Γ ⟨ j ⟩
frame [] i j v i≢j = refl
frame (x ∷ Γ) zero (suc j) v z≢s = refl
frame (x ∷ Γ) (suc i) zero v s≢z = refl
frame (x ∷ Γ) (suc i) (suc j) v (s≢s i≢j) = frame Γ i j v i≢j

-- A second refinement of the same slot replaces the first.
≔-idem : ∀ (Γ : List A) i v w → Γ [ i ≔ v ] [ i ≔ w ] ≡ Γ [ i ≔ w ]
≔-idem [] i v w = refl
≔-idem (x ∷ Γ) zero v w = refl
≔-idem (x ∷ Γ) (suc i) v w rewrite ≔-idem Γ i v w = refl

-- Refining a slot outside the context changes nothing.
≔-beyond : ∀ (Γ : List A) v → Γ [ size Γ ≔ v ] ≡ Γ
≔-beyond [] v = refl
≔-beyond (x ∷ Γ) v rewrite ≔-beyond Γ v = refl

-- Re-evaluation of the values that mention a refined slot is not modeled;
-- the executable cases check it against the kernel.

------------------------------------------------------------------------
-- Name lookup: linear scan and level index agree

-- `lookup` scans `names`, innermost first, for small contexts. From level 32
-- it consults `name_indices`, a persistent map from each name to the level
-- of its latest binding, built by adding the names from the outermost
-- level upward, and converts the level to an index as level - 1 - slot.
-- The model takes the map as a function and proves that both paths return
-- the innermost binding. It does not model `Scope.Names` itself, the
-- threshold at which the index starts, or the rebuild in `with_names`.

open import Agda.Builtin.Nat using (_==_; _-_)
open import Agda.Builtin.Bool using (Bool; true; false)

Name : Set
Name = List ℕ

_∧_ : Bool → Bool → Bool
true ∧ right = right
false ∧ right = false

same : Name → Name → Bool
same [] [] = true
same [] (b ∷ bs) = false
same (a ∷ as) [] = false
same (a ∷ as) (b ∷ bs) = (a == b) ∧ same as bs

mapMaybe : ∀ {B C : Set} → (B → C) → Maybe B → Maybe C
mapMaybe f nothing = nothing
mapMaybe f (just value) = just (f value)

cong : ∀ {B C : Set} (f : B → C) {x y} → x ≡ y → f x ≡ f y
cong f refl = refl

-- `local`: the index of the first equal name.
local : Name → List Name → Maybe ℕ
local name [] = nothing
local name (candidate ∷ rest) with same name candidate
... | true = just 0
... | false = mapMaybe suc (local name rest)

-- `push_name`: the newest name is added at the current level and replaces
-- any earlier binding of the same name.
index : List Name → Name → Maybe ℕ
index [] name = nothing
index (newest ∷ older) name with same name newest
... | true = just (size older)
... | false = index older name

-- Level to index conversion of the indexed path.
indexed : List Name → Name → Maybe ℕ
indexed names name = mapMaybe (λ slot → size names - 1 - slot) (index names name)

infix 4 _<_
data _<_ : ℕ → ℕ → Set where
  z<s : ∀ {n} → zero < suc n
  s<s : ∀ {m n} → m < n → suc m < suc n

<-step : ∀ {m n} → m < n → m < suc n
<-step z<s = z<s
<-step (s<s below) = s<s (<-step below)

<-self : ∀ n → n < suc n
<-self zero = z<s
<-self (suc n) = s<s (<-self n)

-- Every level in the index lies below the current level.
index-bounded : ∀ names name {slot} → index names name ≡ just slot →
  slot < size names
index-bounded (newest ∷ older) name found with same name newest
index-bounded (newest ∷ older) name refl | true = <-self (size older)
... | false = <-step (index-bounded older name found)

-- One more binding outside the slot adds one to its index.
∸-below : ∀ {slot level} → slot < level → level - slot ≡ suc (level - suc slot)
∸-below {zero} {suc level} z<s = refl
∸-below {suc slot} {suc level} (s<s below) = ∸-below below

∸-pred : ∀ level slot → level - 1 - slot ≡ level - suc slot
∸-pred zero zero = refl
∸-pred zero (suc slot) = refl
∸-pred (suc level) slot = refl

∸-suc : ∀ {slot level} → slot < level →
  suc level - 1 - slot ≡ suc (level - 1 - slot)
∸-suc {slot} {level} below =
  trans′ (∸-below below) (cong suc (sym′ (∸-pred level slot)))
  where
  sym′ : ∀ {x y : ℕ} → x ≡ y → y ≡ x
  sym′ refl = refl
  trans′ : ∀ {x y z : ℕ} → x ≡ y → y ≡ z → x ≡ z
  trans′ refl equal = equal

trans : ∀ {B : Set} {x y z : B} → x ≡ y → y ≡ z → x ≡ z
trans refl equal = equal

outer-step : ∀ older name →
  mapMaybe (λ slot → suc (size older) - 1 - slot) (index older name) ≡
  mapMaybe suc (mapMaybe (λ slot → size older - 1 - slot) (index older name))
outer-step older name with index older name in found
... | nothing = refl
... | just slot = cong just (∸-suc (index-bounded older name found))

zero-gap : ∀ level → suc level - 1 - level ≡ 0
zero-gap zero = refl
zero-gap (suc level) = zero-gap level

-- Both lookups return the innermost binding of the name.
indexed-local : ∀ names name → indexed names name ≡ local name names
indexed-local [] name = refl
indexed-local (newest ∷ older) name with same name newest
... | true = cong just (zero-gap (size older))
... | false =
  trans (outer-step older name) (cong (mapMaybe suc) (indexed-local older name))

_ : indexed ((120 ∷ []) ∷ (121 ∷ []) ∷ (120 ∷ []) ∷ []) (120 ∷ []) ≡ just 0
_ = refl

_ : indexed ((121 ∷ []) ∷ (120 ∷ []) ∷ (120 ∷ []) ∷ []) (120 ∷ []) ≡ just 1
_ = refl
