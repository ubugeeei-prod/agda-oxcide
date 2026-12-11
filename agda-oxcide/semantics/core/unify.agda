{-# OPTIONS --safe --without-K #-}

module unify where

open import Agda.Builtin.Nat using (zero; suc; _+_; _==_; mod-helper) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Unit using (⊤)
open import Agda.Builtin.Sigma using (Σ; _,_)
open import Agda.Primitive using (Level; _⊔_)

module ReciprocalLevels where
  same-result : ∀ {a b result : Level} → a ≡ result → b ≡ result → a ≡ b
  same-result refl refl = refl

  antisymmetry : ∀ {a b : Level} → a ≡ (a ⊔ b) → b ≡ (a ⊔ b) → a ≡ b
  antisymmetry left right = same-result left right

  apply : ∀ {a} {A B : Set a} → List (A → B) → List A → List B
  apply fs xs = []

  data At {a} {A : Set a} : List A → Set a where
    at : ∀ xs → At xs

  private
    variable
      a : Level
      A B : Set a

  shared-level : ∀ {fs : List (A → B)} {xs : List A} → At (apply fs xs)
  shared-level = at []

add-left add-right : ℕ → ℕ → ℕ
add-left k n = k + n
add-right k n = k + n

iterate : (ℕ → ℕ) → ℕ → ℕ
iterate f zero = zero
iterate f (suc n) = f (iterate f n)

-- The calls to iterate remain blocked on n. Their function arguments agree
-- when the checked argument telescopes are applied to a fresh variable.
partial-functions-agree : ∀ k n → iterate (add-left k) n ≡ iterate (add-right k) n
partial-functions-agree k n = refl

module ProductPredicates where
  Pair : Set
  Pair = Σ Bool (λ _ → Bool)

  Product : ∀ {a b} → (Bool → Set a) → (Bool → Set b) → Pair → Set (a ⊔ b)
  Product P Q (x , y) = Σ (P x) (λ _ → Q y)

  Pointwise : ∀ {a b} → (Bool → Bool → Set a) → (Bool → Bool → Set b) →
              Pair → Pair → Set (a ⊔ b)
  Pointwise R S (x , y) (u , v) = Σ (R x u) (λ _ → S y v)

  data Box {a} (P : Pair → Set a) : Set a where
    box : Box P

  value : ∀ {a b} {P : Bool → Set a} {Q : Bool → Set b} → Box (Product P Q)
  value = box

  inferred : ∀ {a b} (R : Bool → Bool → Set a) (S : Bool → Bool → Set b) (xy : Pair) →
             Box (Pointwise R S xy)
  inferred R S xy = value

module DatatypeAlias where
  data Index : ℕ → Set where
    index : ∀ {n} → Index n

  data Tagged : (n : ℕ) → Index n → Set where
    tagged : ∀ {n i} → Tagged n i

  Alias : (n : ℕ) → Index n → Set
  Alias n i = Tagged n i

  data Box (P : (n : ℕ) → Index n → Set) : Set where
    box : Box P

  alias-eta : Tagged ≡ Alias
  alias-eta = refl

  use-alias : Box Tagged → Box Alias
  use-alias tagged-box = tagged-box

  module Universe {a : Level} (A : Set a) where
    data Family {b} (P : A → Set b) : List A → Set (a ⊔ b) where
      family : ∀ xs → Family P xs

    data With {b} (Q : List A → Set b) : Set b where
      with-family : With Q

    value : ∀ {b} {P} → With (Family {b} P)
    value = with-family

    At : List A → Set a
    At xs = Family (λ _ → A) xs

    inferred : With At
    inferred = value

length : List ℕ → ℕ
length [] = zero
length (_ ∷ xs) = suc (length xs)

offset : ∀ m {n} → suc (n + m) ≡ suc (n + m) → ℕ
offset m {n} _ = n

-- Addition may return a list length that is itself blocked. A different
-- rigid head lets conversion recover the first addend from two sums.
get-offset : List ℕ → List ℕ → ℕ
get-offset xs zs = offset (length xs) (refl {x = length (zero ∷ zs) + length xs})

blocked-addends : get-offset (1 ∷ []) (2 ∷ 3 ∷ []) ≡ 2
blocked-addends = refl

module FixedListSuffix where
  append : List ℕ → List ℕ → List ℕ
  append [] ys = ys
  append (x ∷ xs) ys = x ∷ append xs ys

  tail : List ℕ → List ℕ
  tail [] = []
  tail (x ∷ xs) = xs

  tails-agree : ∀ {xs ys} → xs ≡ ys → tail xs ≡ tail ys
  tails-agree refl = refl

  suffix-cancellation : ∀ prefix {left right} →
                        append prefix left ≡ append prefix right → left ≡ right
  suffix-cancellation [] proof = proof
  suffix-cancellation (x ∷ prefix) proof =
    suffix-cancellation prefix (tails-agree proof)

  copy : List ℕ → List ℕ
  copy [] = []
  copy (x ∷ xs) = x ∷ copy xs

  data At (xs : List ℕ) : Set where
    at : At xs

  atAppend : (xs ys : List ℕ) → At (append xs ys)
  atAppend xs ys = at

  inferPrefix : (xs ys : List ℕ) → At (append (copy xs) (copy ys))
  inferPrefix xs ys = atAppend _ (copy ys)

  inferredPrefix : ∀ xs ys → inferPrefix xs ys ≡ atAppend (copy xs) (copy ys)
  inferredPrefix xs ys = refl

  -- A free suffix could be the entire result of the rigid application.
  alternativeSpine : ∀ xs ys → append [] (append (copy xs) (copy ys)) ≡
                      append (copy xs) (copy ys)
  alternativeSpine xs ys = refl

module Remainder where
  data Empty : Set where

  Positive : ℕ → Set
  Positive zero = Empty
  Positive (suc _) = ⊤

  record Divisor (n : ℕ) : Set where
    field positive : Positive n

  remainder : (n d : ℕ) → .{{_ : Divisor d}} → ℕ
  remainder n (suc d) = mod-helper 0 d n d

  congruence : ∀ {n m d} → .{{_ : Divisor d}} → n ≡ m → remainder n d ≡ remainder m d
  congruence refl = refl

  -- Comparing the blocked remainders determines the implicit divisor.
  inferred-divisor : ∀ {n m} d → .{{_ : Divisor d}} → n ≡ m → remainder n d ≡ remainder m d
  inferred-divisor d equality = congruence equality

-- Two different variables of a fieldless eta record have the same
-- record expansion. The domain, including its parameters, matters.
unit-eta : (x y : ⊤) → x ≡ y
unit-eta _ _ = refl

record WrappedUnit : Set where
  field
    content : ⊤

wrapped-unit-eta : (x y : WrappedUnit) → x ≡ y
wrapped-unit-eta _ _ = refl

record Tag (A : Set) : Set where

parameterized-unit-eta : ∀ {A} (x y : Tag A) → x ≡ y
parameterized-unit-eta _ _ = refl

-- The domain of the constructor field identifies a dependent function
-- whose result record has no relevant observations at any input.
record Hidden (A : Set) : Set where
  field
    .carrier : A

Carrier : ℕ → Set
Carrier zero = ℕ
Carrier (suc n) = Bool

data Outcome : Set where
  answer : ((n : ℕ) → Hidden (Carrier n)) → Outcome

answers-agree : (f g : (n : ℕ) → Hidden (Carrier n)) → answer f ≡ answer g
answers-agree f g = refl

-- The payloads are abstract. Each write records the previous cell, and
-- undo visits the writes newest first, including repeated writes.
read : ℕ → List ℕ → ℕ
read i [] = 0
read zero (x ∷ xs) = x
read (suc i) (x ∷ xs) = read i xs

write : ℕ → ℕ → List ℕ → List ℕ
write i value [] = []
write zero value (x ∷ xs) = value ∷ xs
write (suc i) value (x ∷ xs) = x ∷ write i value xs

undo-write : ∀ i value cells →
  write i (read i cells) (write i value cells) ≡ cells
undo-write i value [] = refl
undo-write zero value (x ∷ xs) = refl
undo-write (suc i) value (x ∷ xs) rewrite undo-write i value xs = refl

data Edit : Set where
  set-at : ℕ → ℕ → Edit

apply-edits : List Edit → List ℕ → List ℕ
apply-edits [] cells = cells
apply-edits (set-at i value ∷ edits) cells =
  apply-edits edits (write i value cells)

undo-edits : List Edit → List ℕ → List ℕ → List ℕ
undo-edits [] original final = final
undo-edits (set-at i value ∷ edits) original final =
  write i (read i original) (undo-edits edits (write i value original) final)

rollback-restores-cells : ∀ edits cells →
  undo-edits edits cells (apply-edits edits cells) ≡ cells
rollback-restores-cells [] cells = refl
rollback-restores-cells (set-at i value ∷ edits) cells
  rewrite rollback-restores-cells edits (write i value cells) =
  undo-write i value cells

-- A metavariable applied to distinct variables, ?m x₀ … xₙ = t, is solved by
-- renaming t: each variable of the spine becomes the parameter at its
-- position. Finding the positions is specified in `rename.agda`.

-- A variable that is given twice, ?m x x = t. A solution that does not
-- mention x is right whichever position is meant,
ignores : ∀ {A B : Set} (t : B) (x : A) → (λ (a b : A) → t) x x ≡ t
ignores t x = refl

-- but one that mentions it is not determined: both functions below satisfy
-- ?m x x = x, and they are different functions.
first second : ℕ → ℕ → ℕ
first a b = a
second a b = b

first-solves : ∀ x → first x x ≡ x
first-solves x = refl

second-solves : ∀ x → second x x ≡ x
second-solves x = refl

differ : first 0 1 ≡ second 0 1 → 0 ≡ 1
differ p = p

-- So such an equation is solved only when t does not mention x, and is
-- postponed otherwise.

-- Postponed, it still says something: ?g f x y x = f x has no use for y.
-- With y dropped, a second equation ?g f x y y = f y is a pattern, and its
-- solution satisfies both.
solution : {A B : Set} → (A → B) → A → A → A → B
solution f x y z = f z

solves₁ : ∀ {A B : Set} (f : A → B) x y → solution f x y x ≡ f x
solves₁ f x y = refl

solves₂ : ∀ {A B : Set} (f : A → B) x y → solution f x y y ≡ f y
solves₂ f x y = refl

-- The first equation alone would not do: this function satisfies it too,
-- and fails the second.
other : (ℕ → ℕ) → ℕ → ℕ → ℕ → ℕ
other f x y z = f x

other-solves₁ : ∀ f x y → other f x y x ≡ f x
other-solves₁ f x y = refl

other-fails₂ : other suc 0 1 1 ≡ suc 1 → 1 ≡ 2
other-fails₂ p = p

-- The second equation ?g from y (to x) = from (to x) lets us remove the
-- middle slot. With it gone, ?g from y y = from y determines the inverse
-- function. The application to x has a rigid head just as y does.
expose-inverse : (to : ℕ → ℕ) {from : ℕ → ℕ} →
                 ((x : ℕ) → from (to x) ≡ x) →
                 (y : ℕ) → from y ≡ from y
expose-inverse to inverse y = refl

infer-inverse : (to from : ℕ → ℕ) →
                ((x : ℕ) → from (to x) ≡ x) →
                (y : ℕ) → from y ≡ from y
infer-inverse to from inverse y = expose-inverse to inverse y

-- A matchable argument changes the reasoning: mask x zero mentions no x
-- after reduction, but its other branch still needs x.
mask : ℕ → ℕ → ℕ
mask x zero = zero
mask x (suc n) = x

mask-at-zero : ∀ x → mask x zero ≡ zero
mask-at-zero x = refl

mask-at-successor : ∀ x n → mask x (suc n) ≡ x
mask-at-successor x n = refl

-- Claim inserts an unknown A under the evidence binder. That unknown
-- cannot depend on evidence, since it occurs in the type of evidence.
-- Its scope is restricted first. The clause then determines A from n.
data Witness (A : Set) : Set where
  witness : A → Witness A

Claim : {A : Set} → Witness A → Set
Claim evidence = ℕ

read-witness : ∀ evidence (claim : Claim evidence) → ℕ
read-witness (witness n) claim = n

read-witness-β : read-witness (witness zero) zero ≡ zero
read-witness-β = refl

-- A function applied to a metavariable against the same function stuck on
-- a variable, f ?m = f x. If every clause of f gives a constructor, f ?m
-- can never reduce to the stuck f x, so the two are equal only as the same
-- application: ?m is x. For the function below that is the only solution,
decide : Bool → ℕ
decide true = 1
decide false = 0

decide-injective : ∀ b c → decide b ≡ decide c → b ≡ c
decide-injective true true p = refl
decide-injective false false p = refl

-- but a function that may reduce to itself has others: skip (suc x) is
-- skip x, so ?m = suc x solves skip ?m = skip x as well as ?m = x does.
skip : ℕ → ℕ
skip zero = zero
skip (suc n) = skip n

skip-two-solutions : ∀ x → skip (suc x) ≡ skip x
skip-two-solutions x = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl proof = proof

cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
cong f refl = refl

-- The result of the only reducing clause of trans is its second argument.
-- With q and r rigid, neither result can be headed by trans. The expected
-- equality determines the missing proof even though trans is stuck on it.
cong-trans : ∀ {A : Set} {x y : A} (p : x ≡ x) (q r : x ≡ y) →
             q ≡ r → trans p q ≡ trans p r
cong-trans p q r equality = cong (trans _) equality

-- Addition returns its second argument at zero and a constructor at suc.
-- The returned variable cannot itself be a stuck application of addition.
left-addend : ∀ {m} n → m + n ≡ m + n → ℕ
left-addend {m} n _ = m

infer-left-addend : ∀ m n → m + n ≡ m + n → ℕ
infer-left-addend m n equality = left-addend n equality

infer-left-addend-β : infer-left-addend 3 5 refl ≡ 3
infer-left-addend-β = refl

-- A successor result determines a successor addend when the right addend
-- is neutral. The remaining sum keeps the same right addend.
infer-successor-addend : ∀ m n → suc (m + n) ≡ suc (m + n) → ℕ
infer-successor-addend m n equality = left-addend n equality

infer-successor-addend-β : infer-successor-addend 3 5 refl ≡ 4
infer-successor-addend-β = refl

infer-literal-addend : ∀ n → suc (suc n) ≡ suc (suc n) → ℕ
infer-literal-addend n equality = left-addend n equality

infer-literal-addend-β : infer-literal-addend 5 refl ≡ 2
infer-literal-addend-β = refl

module GeneralizedMotive where
  data Choice (A B : Set) : Set where
    left : A → Choice A B
    right : B → Choice A B

  choose : ∀ {A B : Set} {P : Choice A B → Set} →
           ((a : A) → P (left a)) → ((b : B) → P (right b)) →
           (x : Choice A B) → P x
  choose f g (left a) = f a
  choose f g (right b) = g b

  combine : ∀ {A B C D : Set} → (A → C) → (B → D) → Choice A B → Choice C D
  combine f g (left a) = left (f a)
  combine f g (right b) = right (g b)

  infixr 8 _◆_
  _◆_ : ∀ {A : Set} {B : A → Set} {P : {a : A} → B a → Set} →
        ({a : A} (b : B a) → P b) → (f : (a : A) → B a) → (a : A) → P (f a)
  (f ◆ g) a = f (g a)

  infix 4 _≗_
  _≗_ : ∀ {A B : Set} → (A → B) → (A → B) → Set
  f ≗ g = ∀ x → f x ≡ g x

  private
    variable
      A B C D E : Set

  -- Both branches return the same generalized result type E.
  compose-choice : {f : A → B} {g : C → D} {h : B → E} {k : D → E} →
                   choose h k ◆ combine f g ≗ choose (h ◆ f) (k ◆ g)
  compose-choice (left a) = refl
  compose-choice (right c) = refl

-- A second returned argument can determine the missing proof. The nested
-- trans on the left has the same head, so that equation alone cannot
-- identify the proof. The equation at refl can do so.
cong-trans-refl : ∀ {A : Set} {x : A} (p q r : x ≡ x) →
                  trans q r ≡ refl → trans p (trans q r) ≡ trans p refl
cong-trans-refl p q r equality = cong (trans _) equality

-- The argument of the unknown function is stuck on a rigid proof. Both
-- endpoints mention p and q, but the known result mentions neither. The
-- remaining equation is a pattern and determines a constant function.
cong-constant : ∀ {A : Set} {x : A} (p q r : x ≡ x) →
                trans p q ≡ trans q p → r ≡ r
cong-constant p q r equality = cong _ equality

-- An eta record result can agree with a stuck call at every field without
-- the scrutinees agreeing. A constructor return leaves this possibility open.
record ErasedResult : Set where
  constructor hide-result
  field
    .number : ℕ

select-result : Bool → ErasedResult → ErasedResult
select-result true value = value
select-result false value = value

eta-result : ∀ b → select-result true (hide-result 0) ≡
                   select-result b (hide-result 0)
eta-result b = refl

-- Substituting refl can leave exactly the stuck application on the other
-- side. Inferring that the first arguments are equal would lose a solution.
trans-returns-same-head : ∀ {A : Set} {x y : A} (p : x ≡ x) (q : x ≡ y) →
                          trans refl (trans p q) ≡ trans p q
trans-returns-same-head p q = refl

-- Records. A record with eta-equality is compared field by field against the
-- projections of the other side, and an irrelevant field is not compared at
-- all: every two values of it are equal.

record Box (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    .snd : B

-- A value is its constructor applied to its fields,
η : ∀ {A B : Set} (p : Box A B) .(b : B) → p ≡ (Box.fst p , b)
η p b = refl

-- so two values that agree on the relevant field are equal,
relevant-decides : ∀ {A B : Set} (a : A) .(b b′ : B) →
                   _≡_ {A = Box A B} (a , b) (a , b′)
relevant-decides a b b′ = refl

-- and that field is all there is to tell them apart.
ext : ∀ {A B : Set} (p q : Box A B) → Box.fst p ≡ Box.fst q → p ≡ q
ext (a , _) (.a , _) refl = refl

module FunctionSorts where
  open import Agda.Primitive using (Level; Setω; lsuc; _⊔_)

  -- An inner binder leaves the levels of outer variables in scope.
  independent : (a b : Level) → Set (lsuc (a ⊔ b))
  independent a b = ℕ → Set (a ⊔ b)

  -- A result that mentions the binder's level belongs to Setω.
  dependent : Setω
  dependent = (a : Level) → Set a
