{-# OPTIONS --safe --without-K #-}

module termination where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A recursive call is accepted when an argument is a proper part of the
-- caller's pattern. On ℕ, "proper part" is the usual strict order, and the
-- reason this is enough is that the order is well-founded.

infix 4 _<_

data _<_ : ℕ → ℕ → Set where
  <-base : ∀ {n} → n < suc n
  <-step : ∀ {m n} → m < n → m < suc n

-- A field of a constructor is a proper part of the constructed value.
field<constructor : ∀ n → n < suc n
field<constructor n = <-base

-- A part of a part is a part.
<-trans : ∀ {l m n} → l < m → m < n → l < n
<-trans p <-base = <-step p
<-trans p (<-step q) = <-step (<-trans p q)

-- Matching deeper gives a smaller argument still.
deeper : ∀ n → n < suc (suc n)
deeper n = <-step <-base

-- Accessibility: every chain of proper parts below x is finite.
data Acc (x : ℕ) : Set where
  acc : (∀ y → y < x → Acc y) → Acc x

-- Nothing is a proper part of zero.
below-zero : ∀ y → y < zero → Acc y
below-zero y ()

-- Everything below suc n is n or below n.
below-suc : ∀ n → Acc n → ∀ y → y < suc n → Acc y
below-suc n a .n <-base = a
below-suc n (acc below) y (<-step p) = below y p

-- The order is well-founded, so recursion on proper parts terminates.
<-wf : ∀ n → Acc n
<-wf zero = acc below-zero
<-wf (suc n) = acc (below-suc n (<-wf n))

-- Recursion along the order: a function may call itself on smaller arguments.
recurse : (P : ℕ → Set) → (∀ x → (∀ y → y < x → P y) → P x) → ∀ x → Acc x → P x
recurse P step x (acc below) = step x (λ y p → recurse P step y (below y p))

fix : (P : ℕ → Set) → (∀ x → (∀ y → y < x → P y) → P x) → ∀ x → P x
fix P step x = recurse P step x (<-wf x)

-- The analysis of whole call graphs is specified in lib/size_change. The
-- native comparison works on values of every datatype, not only ℕ.

module HiddenIndex where
  data Counter : ℕ → Set where
    finish : Counter zero
    step : {n : ℕ} → Counter n → Counter (suc n)

  copy : {n : ℕ} → Counter n → Counter n
  copy x = x

  -- Matching step gives the caller index suc n. The recursive call has n
  -- even though its explicit argument is an application.
  count : {n : ℕ} → Counter n → ℕ
  count finish = zero
  count (step rest) = suc (count (copy rest))

  example : count (step (step finish)) ≡ 2
  example = refl

module LiteralIndex where
  data Entry : ℕ → Set where
    low : Entry 0
    high : Entry 1_000_000_000

  value : (n : ℕ) → Entry n → ℕ
  value .0 low = 0
  value .1_000_000_000 high = value 0 low

  descends : value 1_000_000_000 high ≡ 0
  descends = refl

module ProjectionDescent where
  record More : Set
  data Many : Set

  record More where
    inductive
    constructor more
    field
      first : ℕ
      rest : Many

  data Many where
    done : Many
    next : More → Many
  open More

  -- Taking the record field preserves size. The next pattern supplies the
  -- strict edge of the mutual recursion.
  count-more : More → ℕ
  count-many : Many → ℕ
  count-more xs = suc (count-many (xs .rest))
  count-many done = zero
  count-many (next xs) = count-more xs

  two : count-many (next (more zero (next (more zero done)))) ≡ 2
  two = refl

-- A function marked INLINE is looked through: [to] calls [go] with its own
-- argument once [sup ∘ go] is replaced by [λ x → sup (go x)], and a lambda
-- at the start of a body is one more parameter. Without the pragma the
-- call to [go] has no arguments to compare.
module InlinedComposition where
  infixr 9 _∘_
  _∘_ : {A B C : Set} → (B → C) → (A → B) → A → C
  f ∘ g = λ x → f (g x)
  {-# INLINE _∘_ #-}

  data Tree : Set where
    leaf : Tree
    node : (ℕ → Tree) → Tree

  to : Tree → Tree
  go : Tree → ℕ → Tree
  to leaf = leaf
  to (node f) = (node ∘ go) (node f)
  go leaf _ = leaf
  go (node f) n = to (f n)

  size : Tree → ℕ
  size leaf = zero
  size (node f) = suc (size (f zero))

  _ : size (to (node λ _ → node λ _ → leaf)) ≡ 2
  _ = refl

------------------------------------------------------------------------
-- Inlining substitutes without capture or escape

-- `shift cutoff amount` adds `amount` to every variable at or above
-- `cutoff`, and `substitute count arguments body` replaces the `count`
-- outermost variables of `body`: under `depth` binders, an index at or
-- above `depth + count` loses `count`, an index in `[depth, depth + count)`
-- becomes `arguments.(count - 1 - (index - depth))` shifted by `depth`, and
-- a smaller index is bound inside. The model has one constructor per shape
-- of `Core.term` that the functions treat differently: variables, atoms
-- (definitions, constructors, metas, literals, Setω), a binder (lambda), a
-- binder with a domain (pi), application, and one child without a binder
-- (projection, Set and Prop levels). Arguments are a function from slot to
-- term. It proves that the array read stays inside `[0, count)`, that
-- substitution into a term weakened past the substituted variables gives
-- the term back, and that a body scoped over `count + n` variables and
-- arguments scoped over `n` give a result scoped over `n`: no argument
-- variable is captured and no substituted variable escapes. OCaml's `-`
-- matches `∸` here because the guards keep every difference nonnegative,
-- which the model assumes. This is not a refinement proof of
-- termination.ml.

module InlineSubstitution where
  open import Agda.Builtin.Nat using (_+_; _-_) renaming (_<_ to _<ᵇ_)
  open import Agda.Builtin.Bool using (Bool; true; false)

  data Term : Set where
    var : ℕ → Term
    atom : Term
    lam : Term → Term
    pi : Term → Term → Term
    app : Term → Term → Term
    un : Term → Term

  shift : ℕ → ℕ → Term → Term
  shift c a (var i) with i <ᵇ c
  ... | true = var i
  ... | false = var (i + a)
  shift c a atom = atom
  shift c a (lam b) = lam (shift (suc c) a b)
  shift c a (pi d b) = pi (shift c a d) (shift (suc c) a b)
  shift c a (app f x) = app (shift c a f) (shift c a x)
  shift c a (un t) = un (shift c a t)

  -- The slot of `arguments` read for variable i under `depth` binders.
  slot : (count depth i : ℕ) → ℕ
  slot count depth i = (count - 1) - (i - depth)

  module _ (count : ℕ) (arg : ℕ → Term) where
    go : ℕ → Term → Term
    go depth (var i) with i <ᵇ (depth + count)
    ... | false = var (i - count)
    ... | true with i <ᵇ depth
    ...   | true = var i
    ...   | false = shift 0 depth (arg (slot count depth i))
    go depth atom = atom
    go depth (lam b) = lam (go (suc depth) b)
    go depth (pi d b) = pi (go depth d) (go (suc depth) b)
    go depth (app f x) = app (go depth f) (go depth x)
    go depth (un t) = un (go depth t)

  substitute : ℕ → (ℕ → Term) → Term → Term
  substitute count arg body = go count arg 0 body

  ----------------------------------------------------------------------
  -- Arithmetic

  infix 4 _≤_
  data _≤_ : ℕ → ℕ → Set where
    z≤n : ∀ {n} → zero ≤ n
    s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

  cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
  cong f refl = refl

  sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
  sym refl = refl

  trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
  trans refl q = q

  subst : ∀ {A : Set} (P : A → Set) {x y} → x ≡ y → P x → P y
  subst P refl p = p

  ≤-refl : ∀ n → n ≤ n
  ≤-refl zero = z≤n
  ≤-refl (suc n) = s≤s (≤-refl n)

  ≤-trans : ∀ {l m n} → l ≤ m → m ≤ n → l ≤ n
  ≤-trans z≤n q = z≤n
  ≤-trans (s≤s p) (s≤s q) = s≤s (≤-trans p q)

  ≤-step : ∀ {m n} → m ≤ n → m ≤ suc n
  ≤-step z≤n = z≤n
  ≤-step (s≤s p) = s≤s (≤-step p)

  +-zero : ∀ n → n + 0 ≡ n
  +-zero zero = refl
  +-zero (suc n) = cong suc (+-zero n)

  +-suc : ∀ m n → m + suc n ≡ suc (m + n)
  +-suc zero n = refl
  +-suc (suc m) n = cong suc (+-suc m n)

  +-comm : ∀ m n → m + n ≡ n + m
  +-comm zero n = sym (+-zero n)
  +-comm (suc m) n = trans (cong suc (+-comm m n)) (sym (+-suc n m))

  +-assoc : ∀ a b c → (a + b) + c ≡ a + (b + c)
  +-assoc zero b c = refl
  +-assoc (suc a) b c = cong suc (+-assoc a b c)

  ≤-plus : ∀ m n → m ≤ m + n
  ≤-plus zero n = z≤n
  ≤-plus (suc m) n = s≤s (≤-plus m n)

  plus-≤ : ∀ k {m n} → m ≤ n → k + m ≤ k + n
  plus-≤ zero p = p
  plus-≤ (suc k) p = s≤s (plus-≤ k p)

  plus-≤⁻ : ∀ k {m n} → k + m ≤ k + n → m ≤ n
  plus-≤⁻ zero p = p
  plus-≤⁻ (suc k) (s≤s p) = plus-≤⁻ k p

  ≤-+ʳ : ∀ {m n} k → m ≤ n → m + k ≤ n + k
  ≤-+ʳ {m} {n} k p = subst (λ x → x ≤ n + k) (+-comm k m)
    (subst (λ x → k + m ≤ x) (+-comm k n) (plus-≤ k p))

  +∸ : ∀ m n → (m + n) - n ≡ m
  +∸ m zero = +-zero m
  +∸ m (suc n) = trans (cong (_- suc n) (+-suc m n)) (+∸ m n)

  ∸-≤ : ∀ m n → m - n ≤ m
  ∸-≤ m zero = ≤-refl m
  ∸-≤ zero (suc n) = z≤n
  ∸-≤ (suc m) (suc n) = ≤-step (∸-≤ m n)

  data Difference (m n : ℕ) : Set where
    by : ∀ k → n ≡ m + k → Difference m n

  difference : ∀ {m n} → m ≤ n → Difference m n
  difference {n = n} z≤n = by n refl
  difference (s≤s p) with difference p
  ... | by k same = by k (cong suc same)

  +∸ˡ : ∀ m k → (m + k) - m ≡ k
  +∸ˡ zero k = refl
  +∸ˡ (suc m) k = +∸ˡ m k

  <ᵇ-true : ∀ m n → (m <ᵇ n) ≡ true → suc m ≤ n
  <ᵇ-true zero (suc n) p = s≤s z≤n
  <ᵇ-true (suc m) (suc n) p = s≤s (<ᵇ-true m n p)

  <ᵇ-false : ∀ m n → (m <ᵇ n) ≡ false → n ≤ m
  <ᵇ-false m zero p = z≤n
  <ᵇ-false (suc m) (suc n) p = s≤s (<ᵇ-false m n p)

  <-<ᵇ : ∀ m n → suc m ≤ n → (m <ᵇ n) ≡ true
  <-<ᵇ zero (suc n) p = refl
  <-<ᵇ (suc m) (suc n) (s≤s p) = <-<ᵇ m n p

  ≥-<ᵇ : ∀ m n → n ≤ m → (m <ᵇ n) ≡ false
  ≥-<ᵇ m zero p = refl
  ≥-<ᵇ (suc m) (suc n) (s≤s p) = ≥-<ᵇ m n p

  ----------------------------------------------------------------------
  -- The argument read stays inside the array

  slot-inside : ∀ count depth i → depth ≤ i → suc i ≤ depth + count →
    suc (slot count depth i) ≤ count
  slot-inside count depth i low high with difference low
  ... | by j refl rewrite +∸ˡ depth j with plus-≤⁻ depth (subst (_≤ depth + count) (sym (+-suc depth j)) high)
  ...   | below with count
  ...     | suc c = s≤s (∸-≤ c j)
  slot-inside count depth i low high | by j refl | () | zero

  ----------------------------------------------------------------------
  -- Substituting into a weakened term gives it back

  cong₂ : ∀ {A B C : Set} (f : A → B → C) {a b x y} → a ≡ b → x ≡ y → f a x ≡ f b y
  cong₂ f refl refl = refl

  shift-zero : ∀ c t → shift c 0 t ≡ t
  shift-zero c (var i) with i <ᵇ c
  ... | true = refl
  ... | false = cong var (+-zero i)
  shift-zero c atom = refl
  shift-zero c (lam b) = cong lam (shift-zero (suc c) b)
  shift-zero c (pi d b) = cong₂ pi (shift-zero c d) (shift-zero (suc c) b)
  shift-zero c (app f x) = cong₂ app (shift-zero c f) (shift-zero c x)
  shift-zero c (un t) = cong un (shift-zero c t)

  go-shift : ∀ count arg depth t → go count arg depth (shift depth count t) ≡ t
  go-shift count arg depth (var i) with i <ᵇ depth in lt
  ... | true
    rewrite <-<ᵇ i (depth + count) (≤-trans (<ᵇ-true i depth lt) (≤-plus depth count)) | lt = refl
  ... | false
    rewrite ≥-<ᵇ (i + count) (depth + count) (≤-+ʳ count (<ᵇ-false i depth lt)) =
    cong var (+∸ i count)
  go-shift count arg depth atom = refl
  go-shift count arg depth (lam b) = cong lam (go-shift count arg (suc depth) b)
  go-shift count arg depth (pi d b) =
    cong₂ pi (go-shift count arg depth d) (go-shift count arg (suc depth) b)
  go-shift count arg depth (app f x) =
    cong₂ app (go-shift count arg depth f) (go-shift count arg depth x)
  go-shift count arg depth (un t) = cong un (go-shift count arg depth t)

  -- Inlining a body that does not use its parameters leaves it unchanged.
  substitute-weakened : ∀ count arg t → substitute count arg (shift 0 count t) ≡ t
  substitute-weakened count arg t = go-shift count arg 0 t

  ----------------------------------------------------------------------
  -- Scope is preserved

  data Scoped (n : ℕ) : Term → Set where
    var : ∀ {i} → suc i ≤ n → Scoped n (var i)
    atom : Scoped n atom
    lam : ∀ {b} → Scoped (suc n) b → Scoped n (lam b)
    pi : ∀ {d b} → Scoped n d → Scoped (suc n) b → Scoped n (pi d b)
    app : ∀ {f x} → Scoped n f → Scoped n x → Scoped n (app f x)
    un : ∀ {t} → Scoped n t → Scoped n (un t)

  shift-scoped : ∀ c a {m t} → Scoped m t → Scoped (m + a) (shift c a t)
  shift-scoped c a {m} {var i} (var below) with i <ᵇ c
  ... | true = var (≤-trans below (≤-plus m a))
  ... | false = var (≤-+ʳ a below)
  shift-scoped c a atom = atom
  shift-scoped c a (lam b) = lam (shift-scoped (suc c) a b)
  shift-scoped c a (pi d b) = pi (shift-scoped c a d) (shift-scoped (suc c) a b)
  shift-scoped c a (app f x) = app (shift-scoped c a f) (shift-scoped c a x)
  shift-scoped c a (un t) = un (shift-scoped c a t)

  -- An outer variable loses exactly the substituted count.
  outer-below : ∀ depth count n i → depth + count ≤ i → suc i ≤ depth + (count + n) →
    suc (i - count) ≤ depth + n
  outer-below depth count n i low high with difference low
  ... | by j refl =
    subst (λ x → suc x ≤ depth + n) (sym moved)
      (plus-≤⁻ count (subst₂ (λ x y → x ≤ y) (lhs) (rhs) high))
    where
    subst₂ : ∀ {A B : Set} (P : A → B → Set) {a b x y} → a ≡ b → x ≡ y → P a x → P b y
    subst₂ P refl refl p = p
    moved : ((depth + count) + j) - count ≡ depth + j
    moved = trans (cong (_- count) (trans (+-assoc depth count j)
              (trans (cong (depth +_) (+-comm count j)) (sym (+-assoc depth j count)))))
              (+∸ (depth + j) count)
    lhs : suc ((depth + count) + j) ≡ count + suc (depth + j)
    lhs = trans (cong suc (trans (+-assoc depth count j)
            (trans (cong (depth +_) (+-comm count j)) (trans (sym (+-assoc depth j count))
              (+-comm (depth + j) count)))))
            (sym (+-suc count (depth + j)))
    rhs : depth + (count + n) ≡ count + (depth + n)
    rhs = trans (sym (+-assoc depth count n))
            (trans (cong (_+ n) (+-comm depth count)) (+-assoc count depth n))

  go-scoped : ∀ count arg n depth t → (∀ k → suc k ≤ count → Scoped n (arg k)) →
    Scoped (depth + (count + n)) t → Scoped (depth + n) (go count arg depth t)
  go-scoped count arg n depth (var i) args (var below) with i <ᵇ (depth + count) in inner
  ... | false = var (outer-below depth count n i (<ᵇ-false i (depth + count) inner) below)
  ... | true with i <ᵇ depth in bound
  ...   | true = var (≤-trans (<ᵇ-true i depth bound) (≤-plus depth n))
  ...   | false =
    subst (λ x → Scoped x (shift 0 depth (arg (slot count depth i)))) (+-comm n depth)
      (shift-scoped 0 depth (args (slot count depth i)
        (slot-inside count depth i (<ᵇ-false i depth bound) (<ᵇ-true i (depth + count) inner))))
  go-scoped count arg n depth atom args atom = atom
  go-scoped count arg n depth (lam b) args (lam s) = lam (go-scoped count arg n (suc depth) b args s)
  go-scoped count arg n depth (pi d b) args (pi sd sb) =
    pi (go-scoped count arg n depth d args sd) (go-scoped count arg n (suc depth) b args sb)
  go-scoped count arg n depth (app f x) args (app sf sx) =
    app (go-scoped count arg n depth f args sf) (go-scoped count arg n depth x args sx)
  go-scoped count arg n depth (un t) args (un s) = un (go-scoped count arg n depth t args s)

  -- A body over `count` parameters and `n` outer variables, with arguments
  -- over the `n` outer variables, gives a term over those `n` variables.
  substitute-scoped : ∀ count arg n body → (∀ k → suc k ≤ count → Scoped n (arg k)) →
    Scoped (count + n) body → Scoped n (substitute count arg body)
  substitute-scoped count arg n body args scoped = go-scoped count arg n 0 body args scoped
