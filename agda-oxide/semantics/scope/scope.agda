{-# OPTIONS --safe --without-K #-}

module scope where

open import Agda.Builtin.Nat using (zero; suc; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

private
  variable
    A : Set

-- A scope is a list of bindings, newest first. Names are numbers here; the
-- implementation keys a balanced map by spelling.
record Binding (A : Set) : Set where
  constructor _↦_
  field
    name : ℕ
    entity : A

Scope : Set → Set
Scope A = List (Binding A)

infixr 5 _,_↦_

_,_↦_ : Scope A → ℕ → A → Scope A
Γ , k ↦ v = (k ↦ v) ∷ Γ

_⟨_⟩ : Scope A → ℕ → Maybe A
[] ⟨ k ⟩ = nothing
((k′ ↦ v) ∷ Γ) ⟨ k ⟩ with k == k′
... | true = just v
... | false = Γ ⟨ k ⟩

remove : ℕ → Scope A → Scope A
remove k [] = []
remove k ((k′ ↦ v) ∷ Γ) with k == k′
... | true = remove k Γ
... | false = (k′ ↦ v) ∷ remove k Γ

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

-- A new binding is found.
bound : ∀ (Γ : Scope A) k v → (Γ , k ↦ v) ⟨ k ⟩ ≡ just v
bound Γ k v rewrite ==-refl k = refl

-- A later binding shadows an earlier one of the same name.
shadow : ∀ (Γ : Scope A) k v w → ((Γ , k ↦ w) , k ↦ v) ⟨ k ⟩ ≡ just v
shadow Γ k v w = bound (Γ , k ↦ w) k v

-- Binding one name does not change another.
frame : ∀ (Γ : Scope A) k k′ v → (k == k′) ≡ false →
  (Γ , k′ ↦ v) ⟨ k ⟩ ≡ Γ ⟨ k ⟩
frame Γ k k′ v k≢k′ rewrite k≢k′ = refl

-- A removed name is unbound, however often it was bound.
removed : ∀ (Γ : Scope A) k → remove k Γ ⟨ k ⟩ ≡ nothing
removed [] k = refl
removed ((k′ ↦ v) ∷ Γ) k with k == k′ in eq
... | true = removed Γ k
... | false rewrite eq = removed Γ k

-- Removing one name does not change another.
remove-frame : ∀ (Γ : Scope A) k k′ → (k == k′) ≡ false →
  remove k′ Γ ⟨ k ⟩ ≡ Γ ⟨ k ⟩
remove-frame [] k k′ k≢k′ = refl
remove-frame ((k″ ↦ v) ∷ Γ) k k′ k≢k′ with k′ == k″ in eq′ | k == k″ in eq
... | true | true = absurd (==-trans k k″ k′ eq (==-sym k′ k″ eq′)) k≢k′
  where
  ==-sym : ∀ m n → (m == n) ≡ true → (n == m) ≡ true
  ==-sym zero zero p = refl
  ==-sym (suc m) (suc n) p = ==-sym m n p

  ==-trans : ∀ l m n → (l == m) ≡ true → (m == n) ≡ true → (l == n) ≡ true
  ==-trans zero zero zero p q = refl
  ==-trans (suc l) (suc m) (suc n) p q = ==-trans l m n p q

  absurd : ∀ {B : Set} {b : Bool} → b ≡ true → b ≡ false → B
  absurd refl ()
... | true | false = remove-frame Γ k k′ k≢k′
... | false | true rewrite eq = refl
... | false | false rewrite eq = remove-frame Γ k k′ k≢k′

------------------------------------------------------------------------
-- The fixity of a name that several constructors share

-- Each constructor of that name brings what its declaration said: nothing,
-- or a level with an associativity. Different levels leave no usable fixity.
data Associativity : Set where
  left right non : Associativity

data Fixity : Set where
  undeclared : Fixity
  declared : (level : ℕ) → Associativity → Fixity
  conflicting : Fixity

-- Associativities that disagree cancel.
infixl 6 _⊓_

_⊓_ : Associativity → Associativity → Associativity
left ⊓ left = left
right ⊓ right = right
left ⊓ right = non
right ⊓ left = non
non ⊓ a = non
left ⊓ non = non
right ⊓ non = non

level-merge : Bool → ℕ → Associativity → Associativity → Fixity
level-merge true l a b = declared l (a ⊓ b)
level-merge false l a b = conflicting

infixl 5 _⊔_

_⊔_ : Fixity → Fixity → Fixity
undeclared ⊔ g = g
conflicting ⊔ g = conflicting
declared l a ⊔ undeclared = declared l a
declared l a ⊔ conflicting = conflicting
declared l a ⊔ declared m b = level-merge (l == m) l a b

-- A declaration without a fixity changes nothing, on either side.
⊔-identityˡ : ∀ f → undeclared ⊔ f ≡ f
⊔-identityˡ f = refl

⊔-identityʳ : ∀ f → f ⊔ undeclared ≡ f
⊔-identityʳ undeclared = refl
⊔-identityʳ (declared l a) = refl
⊔-identityʳ conflicting = refl

-- Once the levels conflict, no further declaration repairs the name.
⊔-zeroˡ : ∀ f → conflicting ⊔ f ≡ conflicting
⊔-zeroˡ f = refl

⊔-zeroʳ : ∀ f → f ⊔ conflicting ≡ conflicting
⊔-zeroʳ undeclared = refl
⊔-zeroʳ (declared l a) = refl
⊔-zeroʳ conflicting = refl

⊓-idem : ∀ a → a ⊓ a ≡ a
⊓-idem left = refl
⊓-idem right = refl
⊓-idem non = refl

⊓-comm : ∀ a b → a ⊓ b ≡ b ⊓ a
⊓-comm left left = refl
⊓-comm left right = refl
⊓-comm left non = refl
⊓-comm right left = refl
⊓-comm right right = refl
⊓-comm right non = refl
⊓-comm non left = refl
⊓-comm non right = refl
⊓-comm non non = refl

-- Declaring the same fixity twice is declaring it once: two datatypes may
-- share a constructor name and its fixity.
⊔-idem : ∀ f → f ⊔ f ≡ f
⊔-idem undeclared = refl
⊔-idem conflicting = refl
⊔-idem (declared l a) rewrite ==-refl l | ⊓-idem a = refl

==-comm : ∀ m n → (m == n) ≡ (n == m)
==-comm zero zero = refl
==-comm zero (suc n) = refl
==-comm (suc m) zero = refl
==-comm (suc m) (suc n) = ==-comm m n

==-sound : ∀ m n → (m == n) ≡ true → m ≡ n
==-sound zero zero p = refl
==-sound (suc m) (suc n) p rewrite ==-sound m n p = refl

-- The result does not depend on which declaration is met first, so it does
-- not depend on the order of imports.
⊔-comm : ∀ f g → f ⊔ g ≡ g ⊔ f
⊔-comm undeclared g rewrite ⊔-identityʳ g = refl
⊔-comm conflicting g rewrite ⊔-zeroʳ g = refl
⊔-comm (declared l a) undeclared = refl
⊔-comm (declared l a) conflicting = refl
⊔-comm (declared l a) (declared m b) rewrite ==-comm m l with l == m in same
... | false = refl
... | true rewrite ==-sound l m same | ⊓-comm a b = refl

------------------------------------------------------------------------
-- Modules of one name

-- Two modules may go by one name: a file imported under the name of a
-- datatype it declares, or two files imported under one name. A qualified
-- name is looked up in both.

data Found : Set where
  none : Found
  one : ℕ → Found
  several : Found

decide : Bool → ℕ → Found
decide true n = one n
decide false n = several

infixl 6 _&_

_&_ : Found → Found → Found
none & g = g
several & g = several
one m & none = one m
one m & several = several
one m & one n = decide (m == n) m

-- A module that does not have the name changes nothing.
&-identityʳ : ∀ f → f & none ≡ f
&-identityʳ none = refl
&-identityʳ (one m) = refl
&-identityʳ several = refl

-- A name that is ambiguous stays ambiguous.
&-zeroʳ : ∀ f → f & several ≡ several
&-zeroʳ none = refl
&-zeroʳ (one m) = refl
&-zeroʳ several = refl

-- The same definition reached twice is that definition.
&-idem : ∀ f → f & f ≡ f
&-idem none = refl
&-idem (one m) rewrite ==-refl m = refl
&-idem several = refl

-- The answer does not depend on which module was bound first.
&-comm : ∀ f g → f & g ≡ g & f
&-comm none g rewrite &-identityʳ g = refl
&-comm several g rewrite &-zeroʳ g = refl
&-comm (one m) none = refl
&-comm (one m) several = refl
&-comm (one m) (one n) rewrite ==-comm n m with m == n in same
... | false = refl
... | true rewrite ==-sound m n same = refl

-- Nested modules and the index from name parts to operators are covered by
-- the executable cases, not by these laws.

------------------------------------------------------------------------
-- Filtering and rebinding a scope match rebuilding it

-- `Scope.filter` and `Scope.rebind` replaced rebuilding a scope by adding
-- each kept binding, in increasing name order, to an empty scope. Here a
-- name map is its bindings in strictly increasing name order, `add` is the
-- ordered insertion of `Names.add`, and the operator index is any `step`
-- function applied per added binding, as `index_parts` is. The model
-- proves that filtering the bindings and folding `step` over the result in
-- increasing order gives the same names and the same index as the old
-- rebuild, and likewise for mapping the bindings' values. It does not model
-- the balanced trees of `Map`, the module map, or what `index_parts`
-- computes. This is not a refinement proof of scope.ml.

module Rebuild {V P : Set} (step : P → ℕ → V → P) (start : P) where
  open import Agda.Builtin.Sigma using (Σ; _,_)
  open import Agda.Builtin.Nat using () renaming (_<_ to _<ᵇ_)

  Entry : Set
  Entry = Σ ℕ (λ _ → V)

  -- `Names.add`: replace an equal name, otherwise insert in order.
  insert : ℕ → V → List Entry → List Entry
  insert k v [] = (k , v) ∷ []
  insert k v ((j , w) ∷ bs) with k <ᵇ j | j <ᵇ k
  ... | true | _ = (k , v) ∷ (j , w) ∷ bs
  ... | false | true = (j , w) ∷ insert k v bs
  ... | false | false = (k , v) ∷ bs

  record Built : Set where
    constructor built
    field
      names : List Entry
      parts : P

  add : Built → Entry → Built
  add (built names parts) (k , v) = built (insert k v names) (step parts k v)

  adds : Built → List Entry → Built
  adds s [] = s
  adds s (b ∷ bs) = adds (add s b) bs

  -- The old code: add the bindings, in increasing order, to an empty scope.
  rebuild : List Entry → Built
  rebuild bs = adds (built [] start) bs

  -- The new code: keep the bindings as they are and index them in order.
  index : P → List Entry → P
  index p [] = p
  index p ((k , v) ∷ bs) = index (step p k v) bs

  infixr 5 _++_
  _++_ : List Entry → List Entry → List Entry
  [] ++ ys = ys
  (x ∷ xs) ++ ys = x ∷ (xs ++ ys)

  -- Every name of a list is above a bound.
  data Above (k : ℕ) : List Entry → Set where
    [] : Above k []
    _∷_ : ∀ {j w bs} → (k <ᵇ j) ≡ true → Above k bs → Above k ((j , w) ∷ bs)

  -- Names strictly increase, as `Names.bindings` lists them.
  data Sorted : List Entry → Set where
    [] : Sorted []
    _∷_ : ∀ {k v bs} → Above k bs → Sorted bs → Sorted ((k , v) ∷ bs)

  cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
  cong f refl = refl

  trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
  trans refl q = q

  sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
  sym refl = refl

  ++-[] : ∀ xs → xs ++ [] ≡ xs
  ++-[] [] = refl
  ++-[] (x ∷ xs) = cong (x ∷_) (++-[] xs)

  ++-assoc : ∀ xs ys zs → (xs ++ ys) ++ zs ≡ xs ++ (ys ++ zs)
  ++-assoc [] ys zs = refl
  ++-assoc (x ∷ xs) ys zs = cong (x ∷_) (++-assoc xs ys zs)

  above-mid : ∀ {j} xs k v r → Above j (xs ++ (k , v) ∷ r) → (j <ᵇ k) ≡ true
  above-mid [] k v r (less ∷ rest) = less
  above-mid (x ∷ xs) k v r (less ∷ rest) = above-mid xs k v r rest

  <ᵇ-asym : ∀ j k → (j <ᵇ k) ≡ true → (k <ᵇ j) ≡ false
  <ᵇ-asym zero (suc k) p = refl
  <ᵇ-asym (suc j) (suc k) p = <ᵇ-asym j k p

  sorted-tail : ∀ {k v bs} → Sorted ((k , v) ∷ bs) → Sorted bs
  sorted-tail (above ∷ sorted) = sorted

  -- A name above every present one is inserted at the end.
  insert-end : ∀ k v xs r → Sorted (xs ++ (k , v) ∷ r) → insert k v xs ≡ xs ++ ((k , v) ∷ [])
  insert-end k v [] r sorted = refl
  insert-end k v ((j , w) ∷ xs) r (above ∷ sorted)
    rewrite <ᵇ-asym j k (above-mid xs k v r above) | above-mid xs k v r above =
    cong ((j , w) ∷_) (insert-end k v xs r sorted)

  -- Adding sorted bindings appends them and indexes them in order.
  adds-sorted : ∀ xs p ys → Sorted (xs ++ ys) →
    adds (built xs p) ys ≡ built (xs ++ ys) (index p ys)
  adds-sorted xs p [] sorted = cong (λ n → built n p) (sym (++-[] xs))
  adds-sorted xs p ((k , v) ∷ ys) sorted
    rewrite insert-end k v xs ys sorted =
    trans (adds-sorted (xs ++ ((k , v) ∷ [])) (step p k v) ys
            (subst′ (sym (++-assoc xs ((k , v) ∷ []) ys)) sorted))
      (cong (λ n → built n (index (step p k v) ys)) (++-assoc xs ((k , v) ∷ []) ys))
    where
    subst′ : ∀ {a b} → a ≡ b → Sorted a → Sorted b
    subst′ refl s = s

  filter : (ℕ → V → Bool) → List Entry → List Entry
  filter keep [] = []
  filter keep ((k , v) ∷ bs) with keep k v
  ... | true = (k , v) ∷ filter keep bs
  ... | false = filter keep bs

  mapv : (ℕ → V → V) → List Entry → List Entry
  mapv f [] = []
  mapv f ((k , v) ∷ bs) = (k , f k v) ∷ mapv f bs

  filter-above : ∀ keep {k} bs → Above k bs → Above k (filter keep bs)
  filter-above keep [] [] = []
  filter-above keep ((j , w) ∷ bs) (less ∷ rest) with keep j w
  ... | true = less ∷ filter-above keep bs rest
  ... | false = filter-above keep bs rest

  filter-sorted : ∀ keep bs → Sorted bs → Sorted (filter keep bs)
  filter-sorted keep [] [] = []
  filter-sorted keep ((k , v) ∷ bs) (above ∷ sorted) with keep k v
  ... | true = filter-above keep bs above ∷ filter-sorted keep bs sorted
  ... | false = filter-sorted keep bs sorted

  map-above : ∀ f {k} bs → Above k bs → Above k (mapv f bs)
  map-above f [] [] = []
  map-above f ((j , w) ∷ bs) (less ∷ rest) = less ∷ map-above f bs rest

  map-sorted : ∀ f bs → Sorted bs → Sorted (mapv f bs)
  map-sorted f [] [] = []
  map-sorted f ((k , v) ∷ bs) (above ∷ sorted) = map-above f bs above ∷ map-sorted f bs sorted

  -- `filter` builds what the rebuild of the kept bindings built …
  filter-rebuild : ∀ keep bs → Sorted bs →
    rebuild (filter keep bs) ≡ built (filter keep bs) (index start (filter keep bs))
  filter-rebuild keep bs sorted = adds-sorted [] start (filter keep bs) (filter-sorted keep bs sorted)

  -- … and so does `rebind` for the rebound ones.
  rebind-rebuild : ∀ f bs → Sorted bs →
    rebuild (mapv f bs) ≡ built (mapv f bs) (index start (mapv f bs))
  rebind-rebuild f bs sorted = adds-sorted [] start (mapv f bs) (map-sorted f bs sorted)
