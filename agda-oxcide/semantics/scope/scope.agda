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
