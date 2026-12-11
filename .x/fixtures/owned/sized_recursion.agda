{-# OPTIONS --sized-types #-}
module sized_recursion where

-- Size-based recursion that pinned Agda 2.8.0 accepts. A size variable
-- bound by Size< i is below i where it comes from a constructor pattern of
-- a datatype or of a record declared inductive without eta, or after a
-- coinductive projection.

open import Agda.Builtin.Size

record ⊤ : Set where

-- The bound of a constructor field, with the size a datatype parameter.
module parameter-bound where
  data Nat (i : Size) : Set where
    zero : Nat i
    suc : (j : Size< i) → Nat j → Nat i

  postulate
    sub : ∀ i → Nat i → Nat ∞ → Nat i

  div : ∀ i → Nat i → Nat ∞ → Nat i
  div i zero m = zero
  div i (suc j n) m = suc j (div j (sub j n m) m)

-- The bound of a constructor field, with the size an index that
-- unification identifies with the matched variable's index.
module index-bound where
  data Nat : Size → Set where
    zero : ∀ {i} → Nat i
    suc : ∀ {i} (j : Size< i) → Nat j → Nat i

  postulate
    sub : ∀ {i} → Nat i → Nat ∞ → Nat i

  div : ∀ {i} → Nat i → Nat ∞ → Nat i
  div zero m = zero
  div (suc j n) m = suc j (div (sub n m) m)

  div′ : ∀ i → Nat i → Nat ∞ → Nat i
  div′ i zero m = zero
  div′ .i (suc {i} j n) m = suc j (div′ j (sub n m) m)

-- The successor of a size in an index counts as a constructor.
module successor-index where
  data Nat : Size → Set where
    zero : ∀ {i} → Nat (↑ i)
    suc : ∀ {i} → Nat i → Nat (↑ i)

  postulate
    sub : ∀ {i} → Nat i → Nat ∞ → Nat i

  div : ∀ {i} → Nat i → Nat ∞ → Nat i
  div zero m = zero
  div (suc n) m = suc (div (sub n m) m)

-- A size below ↑ k is below the pattern ↑ k: the successor of its bound
-- cancels against the pattern's.
module successor-bound where
  open successor-index using (Nat; zero; suc)

  postulate
    any : ∀ i → Nat i

  record S (i : Size) : Set where
    coinductive
    field force : ∀ {j : Size< i} → S j
  open S

  f : ∀ i → Nat i → S i
  f .(↑ k) (zero {k}) .force {j} = f j (any j)
  f .(↑ k) (suc {k} n) .force {j} = f k n

-- A record declared inductive without eta keeps its fields usable.
module inductive-record where
  record Below (i : Size) : Set where
    inductive
    no-eta-equality
    pattern
    constructor below
    field j : Size< i

  postulate
    any : ∀ i → Below i

  f : ∀ i → Below i → ⊤
  f i (below j) = f j (any j)

  data Below′ (i : Size) : Set where
    below′ : (j : Size< i) → Below′ i

  postulate
    any′ : ∀ i → Below′ i

  g : ∀ i → Below′ i → ⊤
  g i (below′ j) = g j (any′ j)

-- After a coinductive projection, the sizes it binds are below the
-- record's size, also when the clause is eta-expanded over the rest of
-- its type.
module coinductive-projection where
  record Thunk (F : Size → Set) (i : Size) : Set where
    coinductive
    field force : {j : Size< i} → F j
  open Thunk

  data Conat (i : Size) : Set where
    zero : Conat i
    suc : Thunk Conat i → Conat i

  infinity : ∀ {i} → Conat i
  infinity = suc λ where .force → infinity

  data Delay (A : Set) (i : Size) : Set where
    now : A → Delay A i
    later : Thunk (Delay A) i → Delay A i

  map : ∀ {A B i} → (A → B) → Delay A i → Delay B i
  map f (now a) = now (f a)
  map f (later d) = later λ where .force → map f (d .force)

  record S (i : Size) : Set where
    coinductive
    field next : (k : Size< i) → S k
  open S

  unfold : ∀ i → (j : Size< i) → S j
  unfold i j .next = unfold j

  data D : Size → Set where
    d : ∀ {i} → D i

  record T (i : Size) : Set where
    coinductive
    field step : ∀ {j : Size< i} → T j
  open T

  walk : ∀ i → D i → T i
  walk i d .step {j} = walk j d
