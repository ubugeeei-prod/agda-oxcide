{-# OPTIONS --safe --without-K #-}

module eval where

open import Agda.Builtin.Nat using (zero; suc; _+_; _-_) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Char using (Char; primCharToNat)
open import Agda.Builtin.Char.Properties using (primCharToNatInjective)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.String using (String; primStringToList; primStringFromList)
open import Agda.Builtin.String.Properties
  using (primStringToListInjective; primStringFromListInjective)
open import Agda.Builtin.Strict using (primForce; primForceLemma)
open import Agda.Builtin.Word using (Word64; primWord64FromNat; primWord64ToNat)
open import Agda.Builtin.Word.Properties using (primWord64ToNatInjective)

-- A numeral has a ready head. A variable needs the propositional witness.
strict-ready : ∀ (f : ℕ → ℕ) → primForce 2 f ≡ f 2
strict-ready f = refl

strict-witness : ∀ (x : ℕ) (f : ℕ → ℕ) → primForce x f ≡ f x
strict-witness x f = primForceLemma x f

word-zero : primWord64ToNat (primWord64FromNat 0) ≡ 0
word-zero = refl

word-low-boundary : primWord64ToNat (primWord64FromNat 4294967295) ≡ 4294967295
word-low-boundary = refl

word-high-boundary : primWord64ToNat (primWord64FromNat 4294967296) ≡ 4294967296
word-high-boundary = refl

word-largest-nat : primWord64ToNat (primWord64FromNat 4611686018427387903) ≡ 4611686018427387903
word-largest-nat = refl

word-injective-refl : ∀ (word : Word64) →
  primWord64ToNatInjective word word refl ≡ refl
word-injective-refl word = refl

char-code : primCharToNat 'λ' ≡ 955
char-code = refl

char-injective-refl : ∀ (char : Char) →
  primCharToNatInjective char char refl ≡ refl
char-injective-refl char = refl

string-to-list-injective-refl : ∀ (text : String) →
  primStringToListInjective text text refl ≡ refl
string-to-list-injective-refl text = refl

string-from-list-injective-refl : ∀ (chars : List Char) →
  primStringFromListInjective chars chars refl ≡ refl
string-from-list-injective-refl chars = refl

string-list-round-trip : primStringFromList (primStringToList "λ😀") ≡ "λ😀"
string-list-round-trip = refl

list-string-round-trip : primStringToList (primStringFromList ('λ' ∷ [])) ≡ ('λ' ∷ [])
list-string-round-trip = refl

-- Terms name a variable by its distance from the innermost binder (an index);
-- values name it by its distance from the outermost (a level). With n
-- variables in scope the two are related by ⌊ n , x ⌋ = n ∸ suc x.

⌊_,_⌋ : (n x : ℕ) → ℕ
⌊ n , x ⌋ = n - suc x

+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n rewrite +-suc m n = refl

+-∸-cancelˡ : ∀ m n → (m + n) - m ≡ n
+-∸-cancelˡ zero n = refl
+-∸-cancelˡ (suc m) n = +-∸-cancelˡ m n

+-zero : ∀ m → m + 0 ≡ m
+-zero zero = refl
+-zero (suc m) rewrite +-zero m = refl

+-∸-cancelʳ : ∀ m n → (m + n) - n ≡ m
+-∸-cancelʳ m zero rewrite +-zero m = refl
+-∸-cancelʳ m (suc n) rewrite +-suc m n = +-∸-cancelʳ m n

-- A scope of l + suc k variables has l variables outside the one at level l
-- and k inside it.

-- The variable at level l has index k …
level⇒index : ∀ l k → ⌊ l + suc k , l ⌋ ≡ k
level⇒index zero k = refl
level⇒index (suc l) k = level⇒index l k

-- … and the variable at index k has level l, so quoting a value and
-- evaluating the result name the same variable.
index⇒level : ∀ l k → ⌊ l + suc k , k ⌋ ≡ l
index⇒level l k rewrite +-suc l k = +-∸-cancelʳ l k

-- The conversion is an involution on variables in scope.
⌊⌋-involutive : ∀ l k → ⌊ l + suc k , ⌊ l + suc k , l ⌋ ⌋ ≡ l
⌊⌋-involutive l k rewrite level⇒index l k = index⇒level l k

-- The innermost variable has index 0 and the highest level.
innermost : ∀ n → ⌊ suc n , n ⌋ ≡ 0
innermost zero = refl
innermost (suc n) = innermost n

-- Entering a binder shifts every existing index by one and leaves every
-- level unchanged, which is why values need no shifting.
under-binder : ∀ l k → ⌊ suc (l + suc k) , l ⌋ ≡ suc ⌊ l + suc k , l ⌋
under-binder l k rewrite level⇒index l k | +-suc l k = shifted l k
  where
  shifted : ∀ l k → suc (l + k) - l ≡ suc k
  shifted zero k = refl
  shifted (suc l) k = shifted l k

-- This is the arithmetic of variables only. Closures, case trees, and the
-- level normal form are covered by the executable cases and by core.agda.

module Levels where
  open import Agda.Primitive using (Level; lsuc; _⊔_)

  -- Adding an independent atom to a maximum keeps the meaning of its tail.
  independent : ∀ {a b c : Level} →
    Set (a ⊔ (b ⊔ c)) → Set ((a ⊔ b) ⊔ c)
  independent A = A

  -- Repeated atoms still contribute the largest offset.
  repeated : ∀ {a b : Level} →
    Set (a ⊔ (b ⊔ lsuc a)) → Set (lsuc a ⊔ b)
  repeated A = A

------------------------------------------------------------------------
-- Literal case lookup reads only inside the table

-- `literal_branch` searches the sorted literal cases of a case tree and
-- reads `cases` with `Iarray.unsafe_get` at `lower + (upper - lower) / 2`,
-- recursing on `[lower, middle)` or `[middle + 1, upper)`. The model takes
-- the comparison with each key as an input and proves that every index the
-- search reads lies in the range it started with, so a search over
-- `[0, length cases)` never reads outside the table. `/` is Agda's builtin
-- `div-helper`, equal to OCaml's `/` on these non-negative operands. Literal
-- comparison, the work charge, and the branch returned are not modelled;
-- this is not a refinement proof of eval.ml.

open import Agda.Builtin.Nat using (div-helper) renaming (_<_ to _<ᵇ_)
open import Agda.Builtin.Bool using (Bool; true; false)

infix 4 _≤_
data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

≤-refl : ∀ n → n ≤ n
≤-refl zero = z≤n
≤-refl (suc n) = s≤s (≤-refl n)

≤-trans : ∀ {l m n} → l ≤ m → m ≤ n → l ≤ n
≤-trans z≤n q = z≤n
≤-trans (s≤s p) (s≤s q) = s≤s (≤-trans p q)

≤-step : ∀ {m n} → m ≤ n → m ≤ suc n
≤-step z≤n = z≤n
≤-step (s≤s p) = s≤s (≤-step p)

div-bounded : ∀ k m n j → div-helper k m n j ≤ k + n
div-bounded k m zero j rewrite +-zero k = ≤-refl k
div-bounded k m (suc n) zero rewrite +-suc k n = div-bounded (suc k) m n m
div-bounded k m (suc n) (suc j) rewrite +-suc k n = ≤-step (div-bounded k m n j)

middle : ℕ → ℕ → ℕ
middle lower upper = lower + div-helper 0 1 (upper - lower) 1

-- The midpoint of a non-empty range lies inside it.
data Inside (lower upper index : ℕ) : Set where
  inside : lower ≤ index → suc index ≤ upper → Inside lower upper index

middle-inside : ∀ lower upper → suc lower ≤ upper →
  Inside lower upper (middle lower upper)
middle-inside zero (suc upper) nonempty = inside z≤n (half upper)
  where
  half : ∀ n → suc (div-helper 0 1 (suc n) 1) ≤ suc n
  half zero = s≤s z≤n
  half (suc n) = s≤s (div-bounded 1 1 n 1)
middle-inside (suc lower) (suc upper) (s≤s nonempty)
  with middle-inside lower upper nonempty
... | inside from below = inside (s≤s from) (s≤s below)

data Order : Set where
  less equal greater : Order

-- The indices `literal_branch` reads, given how the literal compares with
-- the key at each index.
probes : (ℕ → Order) → (fuel lower upper : ℕ) → List ℕ
probes order zero lower upper = []
probes order (suc fuel) lower upper with lower <ᵇ upper
... | false = []
... | true with order (middle lower upper)
...   | equal = middle lower upper ∷ []
...   | less = middle lower upper ∷ probes order fuel lower (middle lower upper)
...   | greater =
  middle lower upper ∷ probes order fuel (suc (middle lower upper)) upper

data All (P : ℕ → Set) : List ℕ → Set where
  [] : All P []
  _∷_ : ∀ {x xs} → P x → All P xs → All P (x ∷ xs)

widen : ∀ {lower upper lower′ upper′ xs} → lower ≤ lower′ → upper′ ≤ upper →
  All (Inside lower′ upper′) xs → All (Inside lower upper) xs
widen from to [] = []
widen from to (inside low high ∷ rest) =
  inside (≤-trans from low) (≤-trans high to) ∷ widen from to rest

<ᵇ-true : ∀ m n → (m <ᵇ n) ≡ true → suc m ≤ n
<ᵇ-true zero (suc n) p = s≤s z≤n
<ᵇ-true (suc m) (suc n) p = s≤s (<ᵇ-true m n p)

-- Every read lies in the range the search started with.
probes-inside : ∀ order fuel lower upper →
  All (Inside lower upper) (probes order fuel lower upper)
probes-inside order zero lower upper = []
probes-inside order (suc fuel) lower upper with lower <ᵇ upper in nonempty
... | false = []
... | true with middle-inside lower upper (<ᵇ-true lower upper nonempty)
...   | inside from below with order (middle lower upper)
...     | equal = inside from below ∷ []
...     | less =
  inside from below ∷
    widen (≤-refl lower) (≤-trans (≤-step (≤-refl _)) below)
      (probes-inside order fuel lower (middle lower upper))
...     | greater =
  inside from below ∷
    widen (≤-step from) (≤-refl upper)
      (probes-inside order fuel (suc (middle lower upper)) upper)
