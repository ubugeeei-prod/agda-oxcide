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
