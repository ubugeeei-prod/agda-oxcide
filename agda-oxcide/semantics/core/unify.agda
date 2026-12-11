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

-- Only a call to clauses is finally stuck. Upstream binds _+_ as a
-- primitive and treats its stuck calls as matchable, so the motive
-- λ x → Q x _ over n + d stays unsolved and the declaration is rejected
-- (.x/fixtures/owned/rejected/metas/stuck_sum_motive.agda). The same
-- motive over a clause-defined addition prunes its argument and solves
-- the unknown.
module StuckArguments where
  plus : ℕ → ℕ → ℕ
  plus zero m = m
  plus (suc n) m = suc (plus n m)

  subst : (P : ℕ → Set) {x y : ℕ} → x ≡ y → P x → P y
  subst P refl p = p

  prune-stuck-call : (n d t : ℕ) → plus n d ≡ plus d n →
                     (Q : ℕ → ℕ → Set) → Q (plus n d) t → Q (plus d n) t
  prune-stuck-call n d t e Q q = subst (λ x → Q x _) e q

  -- An eta record constructor of variables is inverted through its
  -- projections. A data constructor can be matched on instead, so
  -- .x/fixtures/owned/rejected/metas/successor_family.agda leaves its
  -- family open.
  uncurry : {C : Σ ℕ (λ _ → ℕ) → Set} →
            ((x y : ℕ) → C (x , y)) → (p : Σ ℕ (λ _ → ℕ)) → C p
  uncurry f (x , y) = f x y

  pair-sum : (x y : ℕ) → uncurry _+_ (x , y) ≡ x + y
  pair-sum x y = refl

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

------------------------------------------------------------------------
-- The pattern fragment has exactly one solution

-- A metavariable may be solved from ?m x₀ … xₙ = t only when the spine is
-- distinct variables and t mentions no other variable. Then renaming t is
-- the one solution. Outside that fragment a solution may not exist, or
-- may not be the only one, so committing to one proves more than the
-- equation says.
--
-- The model is semantic. Variables take values in an arbitrary set V, a
-- term t is any function of the environment, and "t mentions only the
-- variables xs" means that t's value depends only on theirs. A solution is
-- a function of the spine's values (the metavariable is closed over its
-- own context, which the model leaves out). It proves that a solution
-- exists when t depends only on the spine, that two solutions agree on
-- every argument list of the spine's length when the spine is distinct,
-- and, on ℕ, that a constructor in the spine loses uniqueness and a
-- variable outside the spine leaves no solution. Repeated variables are
-- the examples `first` and `second` above. Syntax, the occurs check,
-- pruning, types, and postponement are not modelled; `rename.agda`
-- specifies how positions are found. This is a specification of the rule,
-- not a proof about `unify.ml`.

module PatternFragment {V : Set} (default : V) where
  data Empty : Set where

  Env : Set
  Env = ℕ → V

  data _∈_ (y : ℕ) : List ℕ → Set where
    here : ∀ {xs} → y ∈ (y ∷ xs)
    there : ∀ {x xs} → y ∈ xs → y ∈ (x ∷ xs)

  data Distinct : List ℕ → Set where
    [] : Distinct []
    _∷_ : ∀ {x xs} → (x ∈ xs → Empty) → Distinct xs → Distinct (x ∷ xs)

  map : Env → List ℕ → List V
  map ρ [] = []
  map ρ (x ∷ xs) = ρ x ∷ map ρ xs

  count : ∀ {A : Set} → List A → ℕ
  count [] = 0
  count (_ ∷ as) = suc (count as)

  -- t depends only on the variables xs.
  Within : List ℕ → (Env → V) → Set
  Within xs t = ∀ ρ ρ′ → (∀ y → y ∈ xs → ρ y ≡ ρ′ y) → t ρ ≡ t ρ′

  -- f solves ?m xs = t under every environment.
  Solves : List ℕ → (Env → V) → (List V → V) → Set
  Solves xs t f = ∀ ρ → f (map ρ xs) ≡ t ρ

  -- The environment that gives each spine variable its argument.
  assign : List ℕ → List V → Env
  assign (x ∷ xs) (v ∷ vs) y with y == x
  ... | true = v
  ... | false = assign xs vs y
  assign _ _ y = default

  sym : ∀ {A : Set} {a b : A} → a ≡ b → b ≡ a
  sym refl = refl

  ==-sound : ∀ m n → (m == n) ≡ true → m ≡ n
  ==-sound zero zero p = refl
  ==-sound (suc m) (suc n) p = cong suc (==-sound m n p)

  ==-refl : ∀ n → (n == n) ≡ true
  ==-refl zero = refl
  ==-refl (suc n) = ==-refl n

  -- Renaming t is a solution: the arguments, read back, are the values.
  assign-map : ∀ ρ xs y → y ∈ xs → assign xs (map ρ xs) y ≡ ρ y
  assign-map ρ (x ∷ xs) y inside with y == x in at
  ... | true = cong ρ (sym (==-sound y x at))
  assign-map ρ (x ∷ xs) y here | false with trans (sym (==-refl y)) at
  ... | ()
  assign-map ρ (x ∷ xs) y (there inside) | false = assign-map ρ xs y inside

  rename : List ℕ → (Env → V) → List V → V
  rename xs t vs = t (assign xs vs)

  exists : ∀ xs t → Within xs t → Solves xs t (rename xs t)
  exists xs t within ρ = within (assign xs (map ρ xs)) ρ (assign-map ρ xs)

  -- With a distinct spine, every argument list is the spine's values in some
  -- environment, so two solutions agree everywhere.
  skip-head : ∀ x xs vs v y → (x ∈ xs → Empty) → y ∈ xs →
    assign (x ∷ xs) (v ∷ vs) y ≡ assign xs vs y
  skip-head x xs vs v y fresh inside with y == x in at
  ... | false = refl
  ... | true with ==-sound y x at
  ...   | refl with fresh inside
  ...     | ()

  map-cong : ∀ ρ ρ′ xs → (∀ y → y ∈ xs → ρ y ≡ ρ′ y) → map ρ xs ≡ map ρ′ xs
  map-cong ρ ρ′ [] agree = refl
  map-cong ρ ρ′ (x ∷ xs) agree =
    cong₂′ (agree x here) (map-cong ρ ρ′ xs (λ y inside → agree y (there inside)))
    where
    cong₂′ : ∀ {a b : V} {as bs : List V} → a ≡ b → as ≡ bs → (a ∷ as) ≡ (b ∷ bs)
    cong₂′ refl refl = refl

  suc-injective : ∀ {m n} → suc m ≡ suc n → m ≡ n
  suc-injective refl = refl

  map-assign : ∀ xs vs → Distinct xs → count vs ≡ count xs → map (assign xs vs) xs ≡ vs
  map-assign [] [] [] same = refl
  map-assign (x ∷ xs) (v ∷ vs) (fresh ∷ distinct) same
    rewrite ==-refl x =
    cong (v ∷_)
      (trans (map-cong (assign (x ∷ xs) (v ∷ vs)) (assign xs vs) xs
               (λ y inside → skip-head x xs vs v y fresh inside))
        (map-assign xs vs distinct (suc-injective same)))

  unique : ∀ xs t f g → Distinct xs → Solves xs t f → Solves xs t g →
    ∀ vs → count vs ≡ count xs → f vs ≡ g vs
  unique xs t f g distinct f-solves g-solves vs same =
    trans (cong f (sym (map-assign xs vs distinct same)))
      (trans (f-solves (assign xs vs))
        (trans (sym (g-solves (assign xs vs))) (cong g (map-assign xs vs distinct same))))

-- Outside the fragment, on ℕ. A constructor in the spine, ?m (suc x) = x,
-- says nothing about ?m 0: these two functions both solve it and differ.
pred₁ pred₂ : ℕ → ℕ
pred₁ zero = zero
pred₁ (suc n) = n
pred₂ zero = suc zero
pred₂ (suc n) = n

pred₁-solves : ∀ x → pred₁ (suc x) ≡ x
pred₁-solves x = refl

pred₂-solves : ∀ x → pred₂ (suc x) ≡ x
pred₂-solves x = refl

preds-differ : pred₁ zero ≡ pred₂ zero → zero ≡ suc zero
preds-differ p = p

-- A variable outside the spine, ?m x = y, has no solution at all.
data Never : Set where

outside : (f : ℕ → ℕ) → (∀ x y → f x ≡ y) → Never
outside f solves = absurd (trans (flip (solves 0 0)) (solves 0 1))
  where
  flip : ∀ {a b : ℕ} → a ≡ b → b ≡ a
  flip refl = refl
  absurd : 0 ≡ 1 → Never
  absurd ()

------------------------------------------------------------------------
-- The level order is sound

-- `level_leq` in `unify.ml` decides a ≤ b by normalizing a ⊔ b with
-- `level_maximum` and comparing it with b by `level_equal`. `sort_leq`
-- uses it when a constructor must fit in its datatype's sort, and the
-- rule that index types fit in the data sort without K will use it too.
--
-- A level in normal form is a constant and a list of atoms, each a
-- variable plus an offset; its value under an environment ρ is the
-- maximum of the constant and of ρ x + k over its atoms. `maximum` models
-- `level_maximum`: atoms of the right are inserted into the left, a shared
-- variable keeps the larger offset, and `make` drops a constant that some
-- offset reaches. `equal` models `level_equal`: equal constants, equal
-- numbers of atoms, and every atom of the left among those of the right.
-- The section proves:
--
-- * `leq-sound`: if `leq a b` holds, then a ≤ b under every environment.
--   So a check built on `level_leq` never admits a larger sort.
-- * `leq-closed`: on closed levels, `leq` holds whenever c ≤ d.
-- * Examples evaluate `leq` on the sorts of Agda's large-index errors and
--   on sorts that fit, and `a-not-below-b` shows that rejecting Set a in
--   Set b is right: some environment makes a larger.
--
-- Completeness with variables, that `leq a b` holds whenever a ≤ b under
-- every environment, needs the normal-form invariants (distinct
-- variables, a constant above every offset or zero) and is not proved.
-- The model treats atoms as variables compared by number. It omits
-- metavariables, blocked atoms, and the special case of `level_maximum`
-- that puts a single new left atom in front instead of at the end, which
-- changes only an order that `level_equal` ignores. This is a
-- specification of the algorithm on the model, not a proof about
-- `unify.ml`.
module LevelOrder where
  data Empty : Set where

  data Either (A B : Set) : Set where
    left : A → Either A B
    right : B → Either A B

  cong-suc : ∀ {m n} → m ≡ n → suc m ≡ suc n
  cong-suc refl = refl

  max : ℕ → ℕ → ℕ
  max zero n = n
  max (suc m) zero = suc m
  max (suc m) (suc n) = suc (max m n)

  infix 4 _≤_ _∈_

  data _≤_ : ℕ → ℕ → Set where
    z≤n : ∀ {n} → zero ≤ n
    s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

  ≤-refl : ∀ n → n ≤ n
  ≤-refl zero = z≤n
  ≤-refl (suc n) = s≤s (≤-refl n)

  ≤-trans : ∀ {a b c} → a ≤ b → b ≤ c → a ≤ c
  ≤-trans z≤n _ = z≤n
  ≤-trans (s≤s p) (s≤s q) = s≤s (≤-trans p q)

  ≤-suc : ∀ n → n ≤ suc n
  ≤-suc zero = z≤n
  ≤-suc (suc n) = s≤s (≤-suc n)

  max-left : ∀ m n → m ≤ max m n
  max-left zero n = z≤n
  max-left (suc m) zero = ≤-refl (suc m)
  max-left (suc m) (suc n) = s≤s (max-left m n)

  max-right : ∀ m n → n ≤ max m n
  max-right zero n = ≤-refl n
  max-right (suc m) zero = z≤n
  max-right (suc m) (suc n) = s≤s (max-right m n)

  max-least : ∀ {m n k} → m ≤ k → n ≤ k → max m n ≤ k
  max-least {zero} _ q = q
  max-least {suc m} {zero} p _ = p
  max-least {suc m} {suc n} (s≤s p) (s≤s q) = s≤s (max-least p q)

  max-≤ : ∀ {m n} → m ≤ n → max m n ≡ n
  max-≤ {zero} _ = refl
  max-≤ {suc m} {suc n} (s≤s p) = cong-suc (max-≤ p)

  +-left : ∀ r {k j} → k ≤ j → r + k ≤ r + j
  +-left zero p = p
  +-left (suc r) p = s≤s (+-left r p)

  ≤-+ : ∀ r k → k ≤ r + k
  ≤-+ zero k = ≤-refl k
  ≤-+ (suc r) k = ≤-trans (≤-+ r k) (≤-suc (r + k))

  -- Levels in normal form and their values.
  record Atom : Set where
    constructor atom
    field
      var shift : ℕ

  record Lvl : Set where
    constructor lvl
    field
      constant : ℕ
      atoms : List Atom

  Env : Set
  Env = ℕ → ℕ

  value : Atom → Env → ℕ
  value (atom x k) ρ = ρ x + k

  sem* : List Atom → Env → ℕ
  sem* [] ρ = zero
  sem* (a ∷ as) ρ = max (value a ρ) (sem* as ρ)

  sem : Lvl → Env → ℕ
  sem (lvl c as) ρ = max c (sem* as ρ)

  -- The algorithm.
  infixr 6 _&&_
  infixr 5 _||_

  _&&_ : Bool → Bool → Bool
  true && b = b
  false && _ = false

  _||_ : Bool → Bool → Bool
  true || _ = true
  false || b = b

  _≤ᵇ_ : ℕ → ℕ → Bool
  zero ≤ᵇ _ = true
  suc m ≤ᵇ zero = false
  suc m ≤ᵇ suc n = m ≤ᵇ n

  step : Bool → ℕ → ℕ → List Atom → List Atom → ℕ → List Atom
  step true y j as rest k = atom y (max j k) ∷ as
  step false y j as rest k = atom y j ∷ rest

  insert : List Atom → ℕ → ℕ → List Atom
  insert [] x k = atom x k ∷ []
  insert (atom y j ∷ as) x k = step (x == y) y j as (insert as x k) k

  merge : List Atom → List Atom → List Atom
  merge as [] = as
  merge as (atom x k ∷ bs) = merge (insert as x k) bs

  covered : ℕ → List Atom → Bool
  covered c [] = false
  covered c (atom _ k ∷ as) = (c ≤ᵇ k) || covered c as

  choose : Bool → ℕ → List Atom → Lvl
  choose true c as = lvl zero as
  choose false c as = lvl c as

  make : ℕ → List Atom → Lvl
  make zero as = lvl zero as
  make (suc c) as = choose (covered (suc c) as) (suc c) as

  maximum : Lvl → Lvl → Lvl
  maximum (lvl c as) (lvl d bs) = make (max c d) (merge as bs)

  same-atom : Atom → Atom → Bool
  same-atom (atom x k) (atom y j) = (x == y) && (k == j)

  elem : Atom → List Atom → Bool
  elem a [] = false
  elem a (b ∷ bs) = same-atom a b || elem a bs

  all-in : List Atom → List Atom → Bool
  all-in [] bs = true
  all-in (a ∷ as) bs = elem a bs && all-in as bs

  size : List Atom → ℕ
  size [] = zero
  size (_ ∷ as) = suc (size as)

  equal : Lvl → Lvl → Bool
  equal (lvl c as) (lvl d bs) =
    (c == d) && (size as == size bs) && all-in as bs

  leq : Lvl → Lvl → Bool
  leq a b = equal (maximum a b) b

  -- Boolean and numeric facts.
  &&-left : ∀ {a b} → (a && b) ≡ true → a ≡ true
  &&-left {true} _ = refl
  &&-left {false} ()

  &&-right : ∀ {a b} → (a && b) ≡ true → b ≡ true
  &&-right {true} p = p
  &&-right {false} ()

  ||-cases : ∀ {a b} → (a || b) ≡ true → Either (a ≡ true) (b ≡ true)
  ||-cases {true} _ = left refl
  ||-cases {false} p = right p

  ==-sound : ∀ m n → (m == n) ≡ true → m ≡ n
  ==-sound zero zero _ = refl
  ==-sound zero (suc n) ()
  ==-sound (suc m) zero ()
  ==-sound (suc m) (suc n) p = cong-suc (==-sound m n p)

  ==-refl : ∀ n → (n == n) ≡ true
  ==-refl zero = refl
  ==-refl (suc n) = ==-refl n

  ≤ᵇ-sound : ∀ m n → (m ≤ᵇ n) ≡ true → m ≤ n
  ≤ᵇ-sound zero n _ = z≤n
  ≤ᵇ-sound (suc m) zero ()
  ≤ᵇ-sound (suc m) (suc n) p = s≤s (≤ᵇ-sound m n p)

  -- An atom below some atom of a list is below the list's value.
  data _∈_ {A : Set} (a : A) : List A → Set where
    here : ∀ {as} → a ∈ (a ∷ as)
    there : ∀ {b as} → a ∈ as → a ∈ (b ∷ as)

  member-≤ : ∀ {a as} ρ → a ∈ as → value a ρ ≤ sem* as ρ
  member-≤ {a} ρ (here {as}) = max-left (value a ρ) (sem* as ρ)
  member-≤ ρ (there {b} {as} m) =
    ≤-trans (member-≤ ρ m) (max-right (value b ρ) (sem* as ρ))

  record Below (a : Atom) (bs : List Atom) : Set where
    constructor below
    field
      {higher} : ℕ
      member : atom (Atom.var a) higher ∈ bs
      bound : Atom.shift a ≤ higher

  below-≤ : ∀ {a bs} ρ → Below a bs → value a ρ ≤ sem* bs ρ
  below-≤ {atom x k} ρ (below m le) = ≤-trans (+-left (ρ x) le) (member-≤ ρ m)

  below-there : ∀ {a b bs} → Below a bs → Below a (b ∷ bs)
  below-there (below m le) = below (there m) le

  self-below : ∀ {a as} → a ∈ as → Below a as
  self-below {atom x k} m = below m (≤-refl k)

  all-below : ∀ ρ as bs → (∀ a → a ∈ as → Below a bs) → sem* as ρ ≤ sem* bs ρ
  all-below ρ [] bs f = z≤n
  all-below ρ (a ∷ as) bs f =
    max-least (below-≤ ρ (f a here)) (all-below ρ as bs (λ b m → f b (there m)))

  -- Insertion and merging keep every atom below the result.
  step-keeps : ∀ {a} e y j as rest k → Below a (atom y j ∷ as) →
    (Below a as → Below a rest) → Below a (step e y j as rest k)
  step-keeps true y j as rest k (below here le) _ = below here (≤-trans le (max-left j k))
  step-keeps true y j as rest k (below (there m) le) _ = below (there m) le
  step-keeps false y j as rest k (below here le) _ = below here le
  step-keeps false y j as rest k (below (there m) le) f = below-there (f (below m le))

  insert-keeps : ∀ {a} as x k → Below a as → Below a (insert as x k)
  insert-keeps [] x k (below () _)
  insert-keeps (atom y j ∷ as) x k b =
    step-keeps (x == y) y j as (insert as x k) k b (insert-keeps as x k)

  merge-keeps : ∀ {a} as bs → Below a as → Below a (merge as bs)
  merge-keeps as [] b = b
  merge-keeps as (atom x k ∷ bs) b = merge-keeps (insert as x k) bs (insert-keeps as x k b)

  -- Choosing a constant keeps the atoms and covers the constant.
  make-atoms : ∀ c as ρ → sem* as ρ ≤ sem (make c as) ρ
  make-atoms zero as ρ = ≤-refl (sem* as ρ)
  make-atoms (suc c) as ρ = chosen (covered (suc c) as)
    where
      chosen : ∀ e → sem* as ρ ≤ sem (choose e (suc c) as) ρ
      chosen true = ≤-refl (sem* as ρ)
      chosen false = max-right (suc c) (sem* as ρ)

  covered-sound : ∀ c as ρ → covered c as ≡ true → c ≤ sem* as ρ
  covered-sound c [] ρ ()
  covered-sound c (atom x k ∷ as) ρ p with ||-cases {c ≤ᵇ k} p
  ... | left q =
    ≤-trans (≤ᵇ-sound c k q)
      (≤-trans (≤-+ (ρ x) k) (max-left (ρ x + k) (sem* as ρ)))
  ... | right q =
    ≤-trans (covered-sound c as ρ q) (max-right (ρ x + k) (sem* as ρ))

  make-constant : ∀ c as ρ → c ≤ sem (make c as) ρ
  make-constant zero as ρ = z≤n
  make-constant (suc c) as ρ = chosen (covered (suc c) as) (covered-sound (suc c) as ρ)
    where
      chosen : ∀ e → (e ≡ true → suc c ≤ sem* as ρ) →
        suc c ≤ sem (choose e (suc c) as) ρ
      chosen true f = f refl
      chosen false _ = max-left (suc c) (sem* as ρ)

  -- The left level is below the normalized maximum.
  maximum-above : ∀ a b ρ → sem a ρ ≤ sem (maximum a b) ρ
  maximum-above (lvl c as) (lvl d bs) ρ =
    max-least
      (≤-trans (max-left c d) (make-constant (max c d) (merge as bs) ρ))
      (≤-trans
        (all-below ρ as (merge as bs) (λ a m → merge-keeps as bs (self-below m)))
        (make-atoms (max c d) (merge as bs) ρ))

  -- An equal level is below the level it equals.
  exact : ∀ {x y k j bs} → x ≡ y → k ≡ j → Below (atom x k) (atom y j ∷ bs)
  exact {k = k} refl refl = below here (≤-refl k)

  elem-below : ∀ a bs → elem a bs ≡ true → Below a bs
  elem-below a [] ()
  elem-below (atom x k) (atom y j ∷ bs) p with ||-cases {(x == y) && (k == j)} p
  ... | left q =
    exact (==-sound x y (&&-left q)) (==-sound k j (&&-right {x == y} q))
  ... | right q = below-there (elem-below (atom x k) bs q)

  all-in-below : ∀ as bs → all-in as bs ≡ true → ∀ a → a ∈ as → Below a bs
  all-in-below (a ∷ as) bs p a here = elem-below a bs (&&-left p)
  all-in-below (b ∷ as) bs p a (there m) =
    all-in-below as bs (&&-right {elem b bs} p) a m

  ≤-max-≡ : ∀ {c d} s → c ≡ d → c ≤ max d s
  ≤-max-≡ {c} s refl = max-left c s

  equal-≤ : ∀ m b ρ → equal m b ≡ true → sem m ρ ≤ sem b ρ
  equal-≤ (lvl c ms) (lvl d bs) ρ p =
    max-least (≤-max-≡ (sem* bs ρ) (==-sound c d (&&-left p)))
      (≤-trans
        (all-below ρ ms bs
          (all-in-below ms bs
            (&&-right {size ms == size bs} (&&-right {c == d} p))))
        (max-right d (sem* bs ρ)))

  leq-sound : ∀ a b → leq a b ≡ true → ∀ ρ → sem a ρ ≤ sem b ρ
  leq-sound a b p ρ =
    ≤-trans (maximum-above a b ρ) (equal-≤ (maximum a b) b ρ p)

  -- On closed levels the order is decided completely.
  closed-equal : ∀ d → equal (make d []) (lvl d []) ≡ true
  closed-equal zero = refl
  closed-equal (suc d) rewrite ==-refl d = refl

  leq-closed : ∀ c d → c ≤ d → leq (lvl c []) (lvl d []) ≡ true
  leq-closed c d p rewrite max-≤ p = closed-equal d

  -- Sorts of indices and data types: Set and Set₁, Set a, Set (suc a),
  -- and Set b, with a numbered 0 and b numbered 1.
  set₀ set₁ set-a set-suc-a set-b : Lvl
  set₀ = lvl 0 []
  set₁ = lvl 1 []
  set-a = lvl 0 (atom 0 0 ∷ [])
  set-suc-a = lvl 0 (atom 0 1 ∷ [])
  set-b = lvl 0 (atom 1 0 ∷ [])

  -- `data Is : Set → Set` has an index type in Set₁; Agda reports
  -- NotLeqSort without K.
  _ : leq set₁ set₀ ≡ false
  _ = refl

  _ : leq set₀ set₀ ≡ true
  _ = refl

  -- `_≡_ {a} {A : Set a}` has an index type in Set a.
  _ : leq set-a set-a ≡ true
  _ = refl

  _ : leq set-a set-suc-a ≡ true
  _ = refl

  _ : leq set-suc-a set-a ≡ false
  _ = refl

  -- Set₁ fits Set (suc a): the constant 1 is dropped from 1 ⊔ (a + 1).
  _ : leq set₁ set-suc-a ≡ true
  _ = refl

  _ : maximum set₁ set-suc-a ≡ set-suc-a
  _ = refl

  _ : leq set-a set-b ≡ false
  _ = refl

  -- Rejecting Set a in Set b is right: a may exceed b.
  a-is-one : Env
  a-is-one zero = 1
  a-is-one (suc _) = 0

  one-not-≤-zero : suc zero ≤ zero → Empty
  one-not-≤-zero ()

  a-not-below-b : (∀ ρ → sem set-a ρ ≤ sem set-b ρ) → Empty
  a-not-below-b f = one-not-≤-zero (f a-is-one)

  -- Without K, every index type must fit in the data sort.
  fits : (without-K : Bool) → Lvl → List Lvl → Bool
  fits false d is = true
  fits true d [] = true
  fits true d (i ∷ is) = leq i d && fits true d is

  fits-sound : ∀ d is → fits true d is ≡ true →
    ∀ i → i ∈ is → ∀ ρ → sem i ρ ≤ sem d ρ
  fits-sound d (i ∷ is) p i here = leq-sound i d (&&-left p)
  fits-sound d (j ∷ is) p i (there m) =
    fits-sound d is (&&-right {leq j d} p) i m

  _ : fits true set₀ (set₁ ∷ []) ≡ false
  _ = refl

  _ : fits false set₀ (set₁ ∷ []) ≡ true
  _ = refl

  _ : fits true set-a (set-a ∷ set-a ∷ []) ≡ true
  _ = refl

------------------------------------------------------------------------
-- Zero is the only addend that returns the other

-- `invert_successor_sum` in `unify.ml` solves `?x + m ≟ m`, with m a
-- variable, by assigning zero (record 0473). Committing to one solution is
-- sound only when the equation has no other; otherwise the checker would
-- fix a value that the program leaves open, as the pattern fragment
-- section explains. `zero-solves` and `only-zero` prove
-- that zero solves `x + m ≡ m` for every m and that no other x does, so
-- the assignment loses no solution whatever m later becomes.
--
-- The model is addition on ℕ with Agda's clauses. It does not model the
-- unifier, the forms it leaves open, such as `?x + suc m ≟ suc m`, or
-- metavariables; it is a specification of the rule, not a proof about
-- `unify.ml`.
module ZeroSum where
  data Empty : Set where

  suc-injective : ∀ {m n} → suc m ≡ suc n → m ≡ n
  suc-injective refl = refl

  +-suc : ∀ m n → m + suc n ≡ suc (m + n)
  +-suc zero n = refl
  +-suc (suc m) n rewrite +-suc m n = refl

  -- A successor never returns its second addend.
  never-back : ∀ x m → suc (x + m) ≡ m → Empty
  never-back x zero ()
  never-back x (suc m) p rewrite +-suc x m = never-back x m (suc-injective p)

  zero-solves : ∀ m → zero + m ≡ m
  zero-solves m = refl

  only-zero : ∀ x m → x + m ≡ m → x ≡ zero
  only-zero zero m _ = refl
  only-zero (suc x) m p with never-back x m p
  ... | ()

------------------------------------------------------------------------
-- The level order is complete on simple levels

-- `LevelOrder` proves `leq` sound for every normal-form level and complete
-- for closed ones. This section proves it complete for the levels of
-- `Set n` and `Set (ℓ + k)`: a constant, or one variable plus an offset,
-- the sorts that most datatype and index declarations use. On these,
-- `leq a b` holds exactly when a ≤ b in every environment
-- (`simple-complete` with `leq-sound`). `Holds` lists the cases: two
-- constants in order, a constant at most the offset of a shifted
-- variable, and one variable with a larger offset. A shifted variable is
-- never below a constant, and two different variables are unordered;
-- `order-holds` finds the environment that shows it. Levels with several
-- variables, or a variable and a constant together, are not covered here.
-- This is a specification of the algorithm on the model, not a proof
-- about `unify.ml`.
module LevelCompleteness where
  open LevelOrder

  data Simple : Lvl → Set where
    constant : ∀ n → Simple (lvl n [])
    shifted : ∀ x k → Simple (lvl 0 (atom x k ∷ []))

  data Holds : Lvl → Lvl → Set where
    nn : ∀ {c d} → c ≤ d → Holds (lvl c []) (lvl d [])
    nx : ∀ {c y j} → c ≤ j → Holds (lvl c []) (lvl 0 (atom y j ∷ []))
    xx : ∀ {x k j} → k ≤ j → Holds (lvl 0 (atom x k ∷ [])) (lvl 0 (atom x j ∷ []))

  ≤ᵇ-complete : ∀ {m n} → m ≤ n → (m ≤ᵇ n) ≡ true
  ≤ᵇ-complete z≤n = refl
  ≤ᵇ-complete (s≤s p) = ≤ᵇ-complete p

  -- The check accepts every pair that `Holds` relates.
  holds-leq : ∀ {a b} → Holds a b → leq a b ≡ true
  holds-leq (nn {c} {d} p) = leq-closed c d p
  holds-leq (nx {zero} {y} {j} p) rewrite ==-refl y | ==-refl j = refl
  holds-leq (nx {suc c} {y} {j} p)
    rewrite ≤ᵇ-complete p | ==-refl y | ==-refl j = refl
  holds-leq (xx {x} {k} {j} p)
    rewrite ==-refl x | max-≤ p | ==-refl x | ==-refl j = refl

  -- An environment that gives x the value v and every other variable 0.
  pick : Bool → ℕ → ℕ
  pick true v = v
  pick false v = zero

  at : ℕ → ℕ → Env
  at x v y = pick (x == y) v

  at-here : ∀ x v → at x v x ≡ v
  at-here x v rewrite ==-refl x = refl

  at-other : ∀ x y v → (x == y) ≡ false → at x v y ≡ zero
  at-other x y v p rewrite p = refl

  max-zero : ∀ c → max c zero ≡ c
  max-zero zero = refl
  max-zero (suc c) = refl

  sem-shifted : ∀ x k ρ → sem (lvl 0 (atom x k ∷ [])) ρ ≡ ρ x + k
  sem-shifted x k ρ = max-zero (ρ x + k)

  ≤-≡ : ∀ {a b c d} → a ≡ b → c ≡ d → a ≤ c → b ≤ d
  ≤-≡ refl refl p = p

  not-suc-≤ : ∀ n → suc n ≤ n → Empty
  not-suc-≤ zero ()
  not-suc-≤ (suc n) (s≤s p) = not-suc-≤ n p

  ≤-+-left : ∀ m k → m ≤ (m + k)
  ≤-+-left zero k = z≤n
  ≤-+-left (suc m) k = s≤s (≤-+-left m k)

  absurd : {A : Set} → Empty → A
  absurd ()

  -- Two variables ordered in every environment are the same variable.
  same-var : ∀ x y k j → (∀ v → (v + k) ≤ (at x v y + j)) → x ≡ y
  same-var x y k j f = by-cases (x == y) refl
    where
      by-cases : ∀ b → (x == y) ≡ b → x ≡ y
      by-cases true p = ==-sound x y p
      by-cases false p =
        absurd (not-suc-≤ j
          (≤-trans (≤-+-left (suc j) k)
            (≤-≡ refl (cong (λ n → n + j) (at-other x y (suc j) p)) (f (suc j)))))

  -- The check's answers are the order's on simple levels.
  order-holds : ∀ {a b} → Simple a → Simple b → (∀ ρ → sem a ρ ≤ sem b ρ) → Holds a b
  order-holds (constant c) (constant d) f =
    nn (≤-≡ (max-zero c) (max-zero d) (f (λ _ → zero)))
  order-holds (constant c) (shifted y j) f =
    nx (≤-≡ (max-zero c) (sem-shifted y j (λ _ → zero)) (f (λ _ → zero)))
  order-holds (shifted x k) (constant d) f =
    absurd (not-suc-≤ d (≤-trans (≤-+-left (suc d) k)
      (≤-≡ (trans (sem-shifted x k (at x (suc d))) (cong (λ v → v + k) (at-here x (suc d))))
        (max-zero d) (f (at x (suc d))))))
  order-holds (shifted x k) (shifted y j) f
    with same-var x y k j (λ v →
      ≤-≡ (trans (sem-shifted x k (at x v)) (cong (λ w → w + k) (at-here x v)))
        (sem-shifted y j (at x v)) (f (at x v)))
  ... | refl = xx (≤-≡ (max-zero k) (max-zero j) (f (λ _ → zero)))

  simple-complete : ∀ {a b} → Simple a → Simple b →
    (∀ ρ → sem a ρ ≤ sem b ρ) → leq a b ≡ true
  simple-complete sa sb f = holds-leq (order-holds sa sb f)

------------------------------------------------------------------------
-- The level order is complete on normal forms

-- `LevelCompleteness` covers a constant or one shifted variable. This
-- section covers every level in normal form, including several variables
-- and a variable with a constant, as in `Set (ℓ ⊔ 1)` or `Set (a ⊔ b)`.
-- A level is normal when its variables are distinct and `make` leaves its
-- constant in place: the constant is zero or above every offset. On normal
-- levels, `leq a b` holds exactly when a ≤ b in every environment
-- (`normal-complete` with `leq-sound`).
--
-- The proof has two halves. `atom-below` reads the semantic order back
-- into structure: each atom of a has an atom of b with the same variable
-- and an offset at least as large, which an environment that sends that
-- variable high would otherwise refute. `merge-inv` then follows the
-- merge one inserted atom at a time and shows that the merged atoms are
-- exactly b's atoms, so `equal` compares equal sizes and finds every atom.
--
-- Normality is an assumption about the levels that evaluation produces;
-- this section does not prove that `level_maximum` in `eval.ml` returns
-- normal levels. Two non-normal levels with the same value can be
-- refused: the duplicated atom below survives the merge and changes the
-- size. This is a specification of the algorithm on the model, not a
-- proof about `unify.ml`.
module LevelNormalCompleteness where
  open LevelOrder
  open LevelCompleteness using
    (≤ᵇ-complete; at; at-here; at-other; max-zero; ≤-≡; not-suc-≤; ≤-+-left; absurd)
  open ZeroSum using (+-suc)

  _ : leq (lvl 0 (atom 0 0 ∷ atom 0 0 ∷ [])) (lvl 0 (atom 0 0 ∷ [])) ≡ false
  _ = refl

  sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
  sym refl = refl

  zero-env : Env
  zero-env _ = zero

  data Distinct : List Atom → Set where
    none : Distinct []
    cons : ∀ {x k as} → (∀ {j} → atom x j ∈ as → Empty) → Distinct as →
      Distinct (atom x k ∷ as)

  record Normal (l : Lvl) : Set where
    constructor normal
    field
      apart : Distinct (Lvl.atoms l)
      settled : make (Lvl.constant l) (Lvl.atoms l) ≡ l

  -- Numeric and boolean facts.
  ≤-antisym : ∀ {m n} → m ≤ n → n ≤ m → m ≡ n
  ≤-antisym z≤n z≤n = refl
  ≤-antisym (s≤s p) (s≤s q) = cong-suc (≤-antisym p q)

  ≤ᵇ-false : ∀ m n → (m ≤ᵇ n) ≡ false → suc n ≤ m
  ≤ᵇ-false zero n ()
  ≤ᵇ-false (suc m) zero _ = s≤s z≤n
  ≤ᵇ-false (suc m) (suc n) p = s≤s (≤ᵇ-false m n p)

  peel : ∀ {m n} → suc m ≤ suc n → m ≤ n
  peel (s≤s p) = p

  max-cases : ∀ {n} a b → n ≤ max a b → Either (n ≤ a) (n ≤ b)
  max-cases zero b p = right p
  max-cases (suc a) zero p = left p
  max-cases {zero} (suc a) (suc b) p = left z≤n
  max-cases {suc n} (suc a) (suc b) (s≤s p) with max-cases a b p
  ... | left q = left (s≤s q)
  ... | right q = right (s≤s q)

  ||-true : ∀ b → (b || true) ≡ true
  ||-true true = refl
  ||-true false = refl

  ||-false-left : ∀ {a b} → (a || b) ≡ false → a ≡ false
  ||-false-left {false} _ = refl
  ||-false-left {true} ()

  ||-false-right : ∀ {a b} → (a || b) ≡ false → b ≡ false
  ||-false-right {false} p = p
  ||-false-right {true} ()

  clash : ∀ {A : Set} {b : Bool} → b ≡ false → b ≡ true → A
  clash refl ()

  -- Each atom of a is below an atom of b with the same variable, or some
  -- environment puts a above b.
  data Under (x k : ℕ) : List Atom → Set where
    end : Under x k []
    apart-var : ∀ {y j bs} → (x == y) ≡ false → Under x k bs → Under x k (atom y j ∷ bs)
    lower : ∀ {j bs} → suc j ≤ k → Under x k bs → Under x k (atom x j ∷ bs)

  same-var : ∀ {x k j bs} → Either (Below (atom x k) bs) (Under x k bs) →
    ∀ e → (k ≤ᵇ j) ≡ e →
    Either (Below (atom x k) (atom x j ∷ bs)) (Under x k (atom x j ∷ bs))
  same-var {k = k} {j} _ true p = left (below here (≤ᵇ-sound k j p))
  same-var (left q) false _ = left (below-there q)
  same-var {k = k} {j} (right u) false p = right (lower (≤ᵇ-false k j p) u)

  next-var : ∀ {x k y j bs} → Either (Below (atom x k) bs) (Under x k bs) →
    ∀ e → (x == y) ≡ e →
    Either (Below (atom x k) (atom y j ∷ bs)) (Under x k (atom y j ∷ bs))
  next-var {x} {k} {y} {j} r true p with ==-sound x y p
  ... | refl = same-var r (k ≤ᵇ j) refl
  next-var (left q) false _ = left (below-there q)
  next-var (right u) false p = right (apart-var p u)

  below? : ∀ x k bs → Either (Below (atom x k) bs) (Under x k bs)
  below? x k [] = right end
  below? x k (atom y j ∷ bs) = next-var (below? x k bs) (x == y) refl

  -- Sending x to v above every offset of bs puts bs below v + k.
  under-< : ∀ {x k bs} v → Under x k bs → suc (sem* bs zero-env) ≤ v →
    suc (sem* bs (at x v)) ≤ v + k
  under-< {k = k} v end h = ≤-trans h (≤-+-left v k)
  under-< {x} {k} {atom y j ∷ bs} v (apart-var p u) h =
    max-least
      (≤-≡ (cong (λ w → suc (w + j)) (sym (at-other x y v p))) refl
        (≤-trans (≤-trans (s≤s (max-left j (sem* bs zero-env))) h) (≤-+-left v k)))
      (under-< v u (≤-trans (s≤s (max-right j (sem* bs zero-env))) h))
  under-< {x} {k} {atom _ j ∷ bs} v (lower q u) h =
    max-least
      (≤-≡ (trans (+-suc v j) (cong (λ w → suc (w + j)) (sym (at-here x v)))) refl
        (+-left v q))
      (under-< v u (≤-trans (s≤s (max-right j (sem* bs zero-env))) h))

  escape : ∀ c as d bs {x k} → (∀ ρ → sem (lvl c as) ρ ≤ sem (lvl d bs) ρ) →
    atom x k ∈ as → Under x k bs → Empty
  escape c as d bs {x} {k} f m u =
    not-suc-≤ (v + k) (≤-trans (s≤s high) (≤-trans (s≤s (f ρ)) low))
    where
      v = suc (max d (sem* bs zero-env))
      ρ = at x v
      high : v + k ≤ sem (lvl c as) ρ
      high = ≤-≡ (cong (λ w → w + k) (at-here x v)) refl
        (≤-trans (member-≤ ρ m) (max-right c (sem* as ρ)))
      low : suc (sem (lvl d bs) ρ) ≤ v + k
      low = max-least
        (≤-trans (s≤s (max-left d (sem* bs zero-env))) (≤-+-left v k))
        (under-< v u (s≤s (max-right d (sem* bs zero-env))))

  atom-below : ∀ c as d bs → (∀ ρ → sem (lvl c as) ρ ≤ sem (lvl d bs) ρ) →
    ∀ {a} → a ∈ as → Below a bs
  atom-below c as d bs f {atom x k} m with below? x k bs
  ... | left q = q
  ... | right u = absurd (escape c as d bs f m u)

  -- Insertion: what it keeps, what it adds, and that variables stay distinct.
  data Inserted (x k : ℕ) (L : List Atom) : Atom → Set where
    new : Inserted x k L (atom x k)
    bumped : ∀ {j} → atom x j ∈ L → Inserted x k L (atom x (max j k))
    old : ∀ {a} → a ∈ L → Inserted x k L a

  lift : ∀ {x k L b a} → Inserted x k L a → Inserted x k (b ∷ L) a
  lift new = new
  lift (bumped m) = bumped (there m)
  lift (old m) = old (there m)

  bump : ∀ {x z i k L} → x ≡ z → Inserted x k (atom z i ∷ L) (atom z (max i k))
  bump refl = bumped here

  step-members : ∀ e {x z i k L rest a} → (x == z) ≡ e →
    a ∈ step e z i L rest k → (a ∈ rest → Inserted x k L a) →
    Inserted x k (atom z i ∷ L) a
  step-members true {x} {z} p here _ = bump (==-sound x z p)
  step-members true p (there m) _ = old (there m)
  step-members false p here _ = old here
  step-members false p (there m) f = lift (f m)

  insert-members : ∀ L x k {a} → a ∈ insert L x k → Inserted x k L a
  insert-members [] x k here = new
  insert-members [] x k (there ())
  insert-members (atom z i ∷ L) x k m =
    step-members (x == z) refl m (insert-members L x k)

  hit-true : ∀ {x y j k L} rest → x ≡ y →
    (∀ {i} → atom x i ∈ (atom y j ∷ L) → i ≤ k) → atom x k ∈ step true y j L rest k
  hit-true rest refl h rewrite max-≤ (h here) = here

  insert-hit : ∀ L x k → (∀ {i} → atom x i ∈ L → i ≤ k) → atom x k ∈ insert L x k
  insert-hit [] x k h = here
  insert-hit (atom y j ∷ L) x k h = go (x == y) refl
    where
      go : ∀ e → (x == y) ≡ e → atom x k ∈ step e y j L (insert L x k) k
      go true p = hit-true (insert L x k) (==-sound x y p) h
      go false _ = there (insert-hit L x k (λ m → h (there m)))

  step-other : ∀ e {x y j z i} L rest k → (x == y) ≡ false → (x == z) ≡ e →
    atom y j ∈ (atom z i ∷ L) → (atom y j ∈ L → atom y j ∈ rest) →
    atom y j ∈ step e z i L rest k
  step-other true L rest k p q here _ = clash p q
  step-other true L rest k p q (there m) _ = there m
  step-other false L rest k p q here _ = here
  step-other false L rest k p q (there m) f = there (f m)

  insert-other : ∀ L x k {y j} → (x == y) ≡ false → atom y j ∈ L →
    atom y j ∈ insert L x k
  insert-other [] x k p ()
  insert-other (atom z i ∷ L) x k {y} {j} p m =
    step-other (x == z) {x} {y} {j} {z} {i} L (insert L x k) k p refl m (insert-other L x k p)

  ==-false : ∀ {x z} → (x == z) ≡ false → x ≡ z → Empty
  ==-false {x} p refl = clash p (==-refl x)

  fresh-gone : ∀ {z x k L j} → (x == z) ≡ false → (∀ {i} → atom z i ∈ L → Empty) →
    Inserted x k L (atom z j) → Empty
  fresh-gone {z} p f new = ==-false {z} p refl
  fresh-gone {z} p f (bumped _) = ==-false {z} p refl
  fresh-gone p f (old n) = f n

  step-distinct : ∀ e {x z i k L rest} → (x == z) ≡ e → Distinct (atom z i ∷ L) →
    (Distinct L → Distinct rest) → (∀ {j} → atom z j ∈ rest → Inserted x k L (atom z j)) →
    Distinct (step e z i L rest k)
  step-distinct true _ (cons f d) _ _ = cons f d
  step-distinct false p (cons f d) g members =
    cons (λ m → fresh-gone p f (members m)) (g d)

  insert-distinct : ∀ L x k → Distinct L → Distinct (insert L x k)
  insert-distinct [] x k _ = cons {x} {k} {[]} (λ ()) none
  insert-distinct (atom z i ∷ L) x k d =
    step-distinct (x == z) refl d (insert-distinct L x k) (insert-members L x k)

  -- A variable has one offset in a list of distinct variables.
  same-offset : ∀ {B x y j h} → Distinct B → atom x j ∈ B → atom y h ∈ B → x ≡ y → j ≡ h
  same-offset (cons _ _) here here _ = refl
  same-offset (cons f _) here (there m) refl = absurd (f m)
  same-offset (cons f _) (there m) here refl = absurd (f m)
  same-offset (cons _ d) (there m) (there n) e = same-offset d m n e

  unique : ∀ {B x j h} → Distinct B → atom x j ∈ B → atom x h ∈ B → j ≡ h
  unique d m n = same-offset d m n refl

  -- Merging b's atoms into a's, one at a time. B is b's atom list, L the
  -- merged list so far, and rest the atoms still to insert.
  record Inv (B L rest : List Atom) : Set where
    field
      apart : Distinct L
      bounded : ∀ {a} → a ∈ L → Below a B
      kept : ∀ {a} → a ∈ B → Either (a ∈ L) (a ∈ rest)
      within : ∀ {a} → a ∈ rest → a ∈ B

  capped : ∀ {B L x k} → Distinct B → (∀ {a} → a ∈ L → Below a B) →
    atom x k ∈ B → ∀ {i} → atom x i ∈ L → i ≤ k
  capped dB bd mk mi with bd mi
  ... | below m le = ≤-≡ refl (unique dB m mk) le

  raised : ∀ {B L x k a} → Distinct B → (∀ {a} → a ∈ L → Below a B) →
    atom x k ∈ B → Inserted x k L a → Below a B
  raised dB bd mk new = self-below mk
  raised dB bd mk (bumped mi) = below mk (max-least (capped dB bd mk mi) (≤-refl _))
  raised dB bd mk (old m) = bd m

  keep-old : ∀ {B L x k y j} → Distinct B → (∀ {a} → a ∈ L → Below a B) →
    atom x k ∈ B → atom y j ∈ B → atom y j ∈ L →
    ∀ e → (x == y) ≡ e → atom y j ∈ insert L x k
  keep-old {L = L} {x} {k} {y} dB bd mk mb ml true p with ==-sound x y p
  ... | refl rewrite unique dB mb mk = insert-hit L x k (capped dB bd mk)
  keep-old {L = L} {x} {k} dB bd mk mb ml false p = insert-other L x k p ml

  keep : ∀ {B L x k rest a} → Distinct B → (∀ {a} → a ∈ L → Below a B) →
    atom x k ∈ B → a ∈ B → Either (a ∈ L) (a ∈ (atom x k ∷ rest)) →
    Either (a ∈ insert L x k) (a ∈ rest)
  keep {x = x} {a = atom y j} dB bd mk mb (left ml) =
    left (keep-old dB bd mk mb ml (x == y) refl)
  keep {L = L} {x} {k} dB bd mk mb (right here) =
    left (insert-hit L x k (capped dB bd mk))
  keep dB bd mk mb (right (there m)) = right m

  insert-inv : ∀ {B L x k rest} → Distinct B → Inv B L (atom x k ∷ rest) →
    Inv B (insert L x k) rest
  insert-inv {B} {L} {x} {k} dB i = record
    { apart = insert-distinct L x k (Inv.apart i)
    ; bounded = λ m → raised dB (Inv.bounded i) mk (insert-members L x k m)
    ; kept = λ m → keep dB (Inv.bounded i) mk m (Inv.kept i m)
    ; within = λ m → Inv.within i (there m)
    }
    where
      mk = Inv.within i here

  merge-inv : ∀ {B} → Distinct B → ∀ L rest → Inv B L rest → Inv B (merge L rest) []
  merge-inv dB L [] i = i
  merge-inv dB L (atom x k ∷ rest) i = merge-inv dB (insert L x k) rest (insert-inv dB i)

  -- At the end the merged atoms are exactly B's.
  merged-in : ∀ {B L} → Inv B L [] → ∀ {a} → a ∈ L → a ∈ B
  merged-in i {atom y j} m with Inv.bounded i m
  ... | below mb le with Inv.kept i mb
  ...   | left ml rewrite unique (Inv.apart i) m ml = mb
  ...   | right ()

  merged-has : ∀ {B L} → Inv B L [] → ∀ {a} → a ∈ B → a ∈ L
  merged-has i m with Inv.kept i m
  ... | left ml = ml
  ... | right ()

  -- Two lists that contain each other, with distinct entries, have one size.
  drop : ∀ {a : Atom} {M} → a ∈ M → List Atom
  drop {M = _ ∷ M} here = M
  drop {M = b ∷ _} (there m) = b ∷ drop m

  drop-size : ∀ {a M} (m : a ∈ M) → size M ≡ suc (size (drop m))
  drop-size here = refl
  drop-size (there m) = cong suc (drop-size m)

  drop-keeps : ∀ {a b M} (m : a ∈ M) → b ∈ M → Either (b ≡ a) (b ∈ drop m)
  drop-keeps here here = left refl
  drop-keeps here (there n) = right n
  drop-keeps (there m) here = right here
  drop-keeps (there m) (there n) with drop-keeps m n
  ... | left e = left e
  ... | right k = right (there k)

  size-≤ : ∀ {L M} → Distinct L → (∀ {a} → a ∈ L → a ∈ M) → size L ≤ size M
  size-≤ {[]} _ _ = z≤n
  size-≤ {atom x k ∷ L} (cons f d) sub =
    ≤-≡ refl (sym (drop-size (sub here))) (s≤s (size-≤ d inner))
    where
      inner : ∀ {a} → a ∈ L → a ∈ drop (sub here)
      inner m with drop-keeps (sub here) (sub (there m))
      ... | left refl = absurd (f m)
      ... | right n = n

  -- equal finds each atom.
  elem-complete : ∀ {a bs} → a ∈ bs → elem a bs ≡ true
  elem-complete {atom x k} here rewrite ==-refl x | ==-refl k = refl
  elem-complete {a} {b ∷ bs} (there m) rewrite elem-complete m = ||-true (same-atom a b)

  all-in-complete : ∀ L {bs} → (∀ {a} → a ∈ L → a ∈ bs) → all-in L bs ≡ true
  all-in-complete [] _ = refl
  all-in-complete (a ∷ L) sub
    rewrite elem-complete (sub here) = all-in-complete L (λ m → sub (there m))

  -- The constant: covered decides whether an offset reaches it.
  covered-complete : ∀ n M → suc n ≤ sem* M zero-env → covered (suc n) M ≡ true
  covered-complete n [] ()
  covered-complete n (atom y k ∷ M) p with max-cases k (sem* M zero-env) p
  ... | left q rewrite ≤ᵇ-complete q = refl
  ... | right q rewrite covered-complete n M q = ||-true (suc n ≤ᵇ k)

  covered-bound : ∀ d M → covered (suc d) M ≡ false → sem* M zero-env ≤ d
  covered-bound d [] _ = z≤n
  covered-bound d (atom y k ∷ M) p =
    max-least (peel (≤ᵇ-false (suc d) k (||-false-left p)))
      (covered-bound d M (||-false-right {suc d ≤ᵇ k} p))

  zero-suc : ∀ {n} → zero ≡ suc n → Empty
  zero-suc ()

  uncovered : ∀ d bs → make (suc d) bs ≡ lvl (suc d) bs → covered (suc d) bs ≡ false
  uncovered d bs = go (covered (suc d) bs) refl
    where
      go : ∀ e → covered (suc d) bs ≡ e → choose e (suc d) bs ≡ lvl (suc d) bs →
        covered (suc d) bs ≡ false
      go true _ e = absurd (zero-suc (cong Lvl.constant e))
      go false p _ = p

  -- With the same atoms, the merged constant settles to b's.
  constant-settles : ∀ c d L bs → make d bs ≡ lvl d bs →
    sem* L zero-env ≤ sem* bs zero-env → sem* bs zero-env ≤ sem* L zero-env →
    c ≤ max d (sem* bs zero-env) → make (max c d) L ≡ lvl d L
  constant-settles zero zero L bs _ _ _ _ = refl
  constant-settles (suc c) zero L bs _ _ up p
    rewrite covered-complete c L (≤-trans p up) = refl
  constant-settles c (suc d) L bs s down _ p
    rewrite max-≤ (≤-trans p (max-least (≤-refl (suc d))
      (≤-trans (covered-bound d bs (uncovered d bs s)) (≤-suc d)))) =
    go (covered (suc d) L) refl
    where
      go : ∀ e → covered (suc d) L ≡ e → choose e (suc d) L ≡ lvl (suc d) L
      go true q = absurd (not-suc-≤ d (≤-trans (covered-sound (suc d) L zero-env q)
        (≤-trans down (covered-bound d bs (uncovered d bs s)))))
      go false _ = refl

  settle-equal : ∀ {m d L bs} → m ≡ lvl d L → size L ≡ size bs →
    all-in L bs ≡ true → equal m (lvl d bs) ≡ true
  settle-equal {d = d} {bs = bs} refl s a
    rewrite ==-refl d | s | ==-refl (size bs) | a = refl

  normal-complete : ∀ {a b} → Normal a → Normal b →
    (∀ ρ → sem a ρ ≤ sem b ρ) → leq a b ≡ true
  normal-complete {lvl c as} {lvl d bs} (normal da _) (normal db sb) f =
    settle-equal
      (constant-settles c d L bs sb
        (all-below zero-env L bs (λ _ m → self-below (merged-in i m)))
        (all-below zero-env bs L (λ _ m → self-below (merged-has i m)))
        (≤-trans (max-left c (sem* as zero-env)) (f zero-env)))
      (≤-antisym (size-≤ (Inv.apart i) (merged-in i)) (size-≤ db (merged-has i)))
      (all-in-complete L (merged-in i))
    where
      L = merge as bs
      i : Inv bs L []
      i = merge-inv db as bs record
        { apart = da
        ; bounded = atom-below c as d bs f
        ; kept = right
        ; within = λ m → m
        }

  -- Two variables, and a variable with a constant.
  set-a⊔b set-b⊔a set-a⊔1 set-a⊔2 set-suc-a⊔b : Lvl
  set-a⊔b = lvl 0 (atom 0 0 ∷ atom 1 0 ∷ [])
  set-b⊔a = lvl 0 (atom 1 0 ∷ atom 0 0 ∷ [])
  set-a⊔1 = lvl 1 (atom 0 0 ∷ [])
  set-a⊔2 = lvl 2 (atom 0 0 ∷ [])
  set-suc-a⊔b = lvl 0 (atom 0 1 ∷ atom 1 0 ∷ [])

  _ : leq set-a⊔b set-b⊔a ≡ true
  _ = refl

  _ : leq set-a⊔1 set-a⊔2 ≡ true
  _ = refl

  _ : leq set-a⊔2 set-a⊔1 ≡ false
  _ = refl

  _ : leq set-a⊔b set-suc-a⊔b ≡ true
  _ = refl
