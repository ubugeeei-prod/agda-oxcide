{-# OPTIONS --safe --without-K #-}

module heads where

open import Agda.Builtin.Nat using (zero; suc; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Char using (Char; primCharToNat)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma using (Σ; _,_; snd)
open import Agda.Primitive using (Level; lzero; _⊔_)

module DependentOperand where
  data Choice (A B : Set) : Set where
    left : A → Choice A B
    right : B → Choice A B

  choose : ∀ {A B : Set} {C : Choice A B → Set} →
           ((x : A) → C (left x)) → ((y : B) → C (right y)) →
           ((decision : Choice A B) → C decision)
  choose f _ (left x) = f x
  choose _ g (right y) = g y

  data Tagged (n : ℕ) : Set where
    tag : Tagged n

  Poly : Set
  Poly = {n : ℕ} → Tagged n → ℕ

  apply-choice : Choice Poly Poly → ℕ
  apply-choice decision = choose (λ f → f (tag {3})) (λ f → f (tag {4})) decision

  finds-domain : apply-choice (right (λ {n} _ → n)) ≡ 4
  finds-domain = refl

module RelationCarrier where
  Rel : Set → Set₁
  Rel A = A → A → Set

  data Less : Rel ℕ where

  less-empty : ∀ {x y} → Less x y → ℕ
  less-empty ()

  data Closure {A : Set} (R : Rel A) (x : A) : A → Set where
    same : Closure R x x

  carry : ∀ {A : Set} {R : Rel A} (E : Rel A) →
    (∀ {x y} → R x y → ℕ) →
    ∀ {x y} → Closure R x y → E x y → E x y
  carry E code closure equality = equality

  less-char : Rel Char
  less-char c d = Less (primCharToNat c) (primCharToNat d)

  at-char : ∀ {c d} → Closure less-char c d → c ≡ d → c ≡ d
  at-char = carry _≡_ less-empty

  inferred-carrier : ∀ {c d} (closure : Closure less-char c d) (eq : c ≡ d) →
    at-char closure eq ≡ carry {A = Char} {R = less-char} _≡_ less-empty closure eq
  inferred-carrier closure eq = refl

data Box (A : Set) : Set where
  pack : A → Box A

data OtherBox (A : Set) : Set where
  pack : A → OtherBox A

map-box : ∀ {A B : Set} → (A → B) → Box A → Box B
map-box f (pack x) = pack (f x)

-- The call to map-box determines the type of the earlier constructor.
map-pack : ∀ {A B : Set} {f : A → B} {b a} →
           b ≡ pack a → map-box f b ≡ pack (f a)
map-pack refl = refl

record Unit : Set where
  constructor unit

record Lifted (ℓ : Level) : Set ℓ where
  constructor lift
  field lower : Unit

lifted : ∀ {ℓ} → Lifted ℓ
lifted = lift unit

record Inverse {a b : Level} (A : Set a) (B : Set b) : Set (a ⊔ b) where
  field
    forward : A → B
    back : B → A
    left : (x : A) → back (forward x) ≡ x
    right : (y : B) → forward (back y) ≡ y

inverse : ∀ {a b} {A : Set a} {B : Set b} →
          (f : A → B) (g : B → A) →
          ((x : A) → g (f x) ≡ x) → ((y : B) → f (g y) ≡ y) → Inverse A B
inverse f g p q = record { forward = f ; back = g ; left = p ; right = q }

-- The expected result fixes the section's codomain before the supplied
-- operand is checked. The laws refer to both maps.
unit-product : (ℓ : Level) (A : Set ℓ) → Inverse (Σ (Lifted ℓ) (λ _ → A)) A
unit-product ℓ A = inverse snd (lifted ,_) (λ _ → refl) (λ _ → refl)

unit-product-back : Inverse.back (unit-product lzero ℕ) 3 ≡ (lifted , 3)
unit-product-back = refl

data One : Set where
  one : One

one-unit : Inverse One Unit
one-unit = inverse (λ { one → unit }) (λ { unit → one })
                   (λ { one → refl }) (λ { unit → refl })

one-unit-back : Inverse.back one-unit unit ≡ one
one-unit-back = refl

-- A name refers to the innermost local variable of that spelling, and to a
-- definition in scope only when no local variable has it.

data Head : Set where
  local : ℕ → Head
  global : ℕ → Head
  unbound : Head

position : ℕ → List ℕ → Maybe ℕ
position x [] = nothing
position x (y ∷ ys) with x == y | position x ys
... | true | _ = just 0
... | false | just i = just (suc i)
... | false | nothing = nothing

resolve : ℕ → (locals globals : List ℕ) → Head
resolve x locals globals with position x locals | position x globals
... | just i | _ = local i
... | nothing | just g = global g
... | nothing | nothing = unbound

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

-- The innermost binding wins: a variable bound last is at index 0.
innermost : ∀ x locals → position x (x ∷ locals) ≡ just 0
innermost x locals rewrite ==-refl x = refl

-- A local variable shadows every definition of the same name.
local-shadows : ∀ x locals globals → resolve x (x ∷ locals) globals ≡ local 0
local-shadows x locals globals rewrite innermost x locals = refl

-- Without a local variable the definition in scope is used.
falls-through : ∀ x globals g →
  position x globals ≡ just g → resolve x [] globals ≡ global g
falls-through x globals g p rewrite p = refl

-- A name bound nowhere is an error, never a guess.
nowhere : ∀ x → resolve x [] [] ≡ unbound
nowhere x = refl

-- Binding another name leaves the index of an outer variable one deeper.
weaken : ∀ x y locals i → (x == y) ≡ false →
  position x locals ≡ just i → position x (y ∷ locals) ≡ just (suc i)
weaken x y locals i x≢y p rewrite x≢y | p = refl

-- Checking an application against a type. While the rest of a function
-- type does not depend on an argument, the argument is set aside and the
-- result is compared first. That is sound because the result is then the
-- same whatever the argument turns out to be: a placeholder stands for it.

Independent : ∀ {A : Set} → (A → Set) → Set₁
Independent {A} B = (x y : A) → B x ≡ B y

-- A codomain that does not mention its argument is independent of it,
constant-independent : ∀ {A : Set} (C : Set) → Independent {A} (λ _ → C)
constant-independent C x y = refl

-- so the result read off with a placeholder is the result of the real
-- application,
early : ∀ {A : Set} (B : A → Set) → Independent B →
        (placeholder actual : A) → B placeholder ≡ B actual
early B independent placeholder actual = independent placeholder actual

-- and that holds through any number of such arguments.
early₂ : ∀ {A₁ A₂ : Set} (B : A₁ → A₂ → Set) →
         ((x₁ y₁ : A₁) (x₂ y₂ : A₂) → B x₁ x₂ ≡ B y₁ y₂) →
         (p₁ a₁ : A₁) (p₂ a₂ : A₂) → B p₁ p₂ ≡ B a₁ a₂
early₂ B independent p₁ a₁ p₂ a₂ = independent p₁ a₁ p₂ a₂

-- Dependency requires a stronger premise. A typed metavariable can stand
-- for an operand only if its solution equals the checked operand.
resolved-result : ∀ {A : Set} (B : A → Set) (placeholder actual : A) →
                  placeholder ≡ actual → B placeholder ≡ B actual
resolved-result B placeholder .placeholder refl = refl

data Numbers : Set where
  _∙_ : ℕ → ℕ → Numbers

data WithFlag : Set where
  _∙_ : Bool → ℕ → WithFlag

congruence : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
congruence f refl = refl

-- The equality result chooses the overloaded section's constructor.
number-section : ∀ {x y : ℕ} → x ≡ y → _≡_ {A = Numbers} (3 ∙ x) (3 ∙ y)
number-section equality = congruence (3 ∙_) equality

number-section-β : number-section {4} refl ≡ refl
number-section-β = refl

-- Both result endpoints determine the same tail in the checked section.
prepend : (f g : ℕ → ℕ) (x : ℕ) (ys : List ℕ) →
  f x ≡ g x → (f x ∷ ys) ≡ (g x ∷ ys)
prepend f g x ys = congruence (_∷ _)

prepend-check : ∀ f g x ys (eq : f x ≡ g x) →
  prepend f g x ys eq ≡ congruence (λ n → n ∷ ys) eq
prepend-check f g x ys eq = refl

-- With ℕ for A, this family has different results at 0 and 1.
Dependent : ℕ → Set
Dependent zero = ℕ
Dependent (suc n) = Bool

-- Constructor overloading, sort names with level subscripts, and the
-- relevance check on variables are covered by the executable cases.

-- The visible index fixes the overloaded constructor in an equality
-- whose carrier type is still unknown.
data Indexed : ℕ → Set where
  start : {n : ℕ} → Indexed (suc n)
  suc : {n : ℕ} → Indexed n → Indexed (suc n)

private
  variable
    n : ℕ

same-successor : suc n ≡ suc n
same-successor = refl

raise-index : {n : ℕ} → Indexed n → Indexed (suc n)
raise-index = suc

raises-start : raise-index (start {n = zero}) ≡ suc start
raises-start = refl

first : {A B : Set} → Σ A (λ _ → B) → A → A
first (a , _) _ = a

-- The second operand determines which result datatype suc builds in the first.
late-successor : first (suc , true) (raise-index {n = 1}) start ≡ raise-index start
late-successor = refl

-- The input to the choice contains only visible records with the
-- requested fields. Multiple paths to a single identity leave it unique.
module RecordChoice where
  data Selection : Set where
    absent : Selection
    one : ℕ → Selection
    several : Selection

  add : Selection → ℕ → Selection
  add absent next = one next
  add several next = several
  add (one chosen) next with chosen == next
  ... | true = one chosen
  ... | false = several

  repeated : ∀ id → add (one id) id ≡ one id
  repeated id rewrite ==-refl id = refl

  distinct : ∀ chosen next → (chosen == next) ≡ false →
    add (one chosen) next ≡ several
  distinct chosen next different rewrite different = refl
