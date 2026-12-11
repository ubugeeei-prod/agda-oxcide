{-# OPTIONS --safe --without-K #-}

module size_change where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)

data ⊥ : Set where

infix 3 ¬_

¬_ : Set → Set
¬ A = A → ⊥

------------------------------------------------------------------------
-- Comparisons

-- An argument of a call is unrelated to a parameter (⁇), not larger than
-- it (≤), or strictly smaller (<).
data Order : Set where
  ⁇ ≤ < : Order

-- Following one call and then another composes their comparisons.
infixl 7 _∘_

_∘_ : Order → Order → Order
⁇ ∘ o = ⁇
≤ ∘ o = o
< ∘ ⁇ = ⁇
< ∘ ≤ = <
< ∘ < = <

-- Two paths between the same pair keep the better comparison.
infixl 6 _⊔_

_⊔_ : Order → Order → Order
⁇ ⊔ o = o
≤ ⊔ ⁇ = ≤
≤ ⊔ ≤ = ≤
≤ ⊔ < = <
< ⊔ o = <

------------------------------------------------------------------------
-- Composition is a monoid with a zero

∘-identityˡ : ∀ o → ≤ ∘ o ≡ o
∘-identityˡ o = refl

∘-identityʳ : ∀ o → o ∘ ≤ ≡ o
∘-identityʳ ⁇ = refl
∘-identityʳ ≤ = refl
∘-identityʳ < = refl

∘-zeroˡ : ∀ o → ⁇ ∘ o ≡ ⁇
∘-zeroˡ o = refl

∘-zeroʳ : ∀ o → o ∘ ⁇ ≡ ⁇
∘-zeroʳ ⁇ = refl
∘-zeroʳ ≤ = refl
∘-zeroʳ < = refl

-- Closing a call graph under composition is well defined.
∘-assoc : ∀ a b c → (a ∘ b) ∘ c ≡ a ∘ (b ∘ c)
∘-assoc ⁇ b c = refl
∘-assoc ≤ b c = refl
∘-assoc < ⁇ c = refl
∘-assoc < ≤ c = refl
∘-assoc < < ⁇ = refl
∘-assoc < < ≤ = refl
∘-assoc < < < = refl

∘-comm : ∀ a b → a ∘ b ≡ b ∘ a
∘-comm ⁇ ⁇ = refl
∘-comm ⁇ ≤ = refl
∘-comm ⁇ < = refl
∘-comm ≤ ⁇ = refl
∘-comm ≤ ≤ = refl
∘-comm ≤ < = refl
∘-comm < ⁇ = refl
∘-comm < ≤ = refl
∘-comm < < = refl

------------------------------------------------------------------------
-- The better comparison is a semilattice

⊔-idem : ∀ o → o ⊔ o ≡ o
⊔-idem ⁇ = refl
⊔-idem ≤ = refl
⊔-idem < = refl

⊔-comm : ∀ a b → a ⊔ b ≡ b ⊔ a
⊔-comm ⁇ ⁇ = refl
⊔-comm ⁇ ≤ = refl
⊔-comm ⁇ < = refl
⊔-comm ≤ ⁇ = refl
⊔-comm ≤ ≤ = refl
⊔-comm ≤ < = refl
⊔-comm < ⁇ = refl
⊔-comm < ≤ = refl
⊔-comm < < = refl

⊔-assoc : ∀ a b c → (a ⊔ b) ⊔ c ≡ a ⊔ (b ⊔ c)
⊔-assoc ⁇ b c = refl
⊔-assoc ≤ ⁇ c = refl
⊔-assoc ≤ ≤ ⁇ = refl
⊔-assoc ≤ ≤ ≤ = refl
⊔-assoc ≤ ≤ < = refl
⊔-assoc ≤ < c = refl
⊔-assoc < b c = refl

⊔-identityˡ : ∀ o → ⁇ ⊔ o ≡ o
⊔-identityˡ o = refl

-- Matrix composition takes the best path through every middle argument; it is
-- associative because composition distributes over the better comparison.
∘-distribˡ-⊔ : ∀ a b c → a ∘ (b ⊔ c) ≡ (a ∘ b) ⊔ (a ∘ c)
∘-distribˡ-⊔ ⁇ b c = refl
∘-distribˡ-⊔ ≤ b c = refl
∘-distribˡ-⊔ < ⁇ c = refl
∘-distribˡ-⊔ < ≤ ⁇ = refl
∘-distribˡ-⊔ < ≤ ≤ = refl
∘-distribˡ-⊔ < ≤ < = refl
∘-distribˡ-⊔ < < c = refl

------------------------------------------------------------------------
-- Iterating a loop

-- o ^ n follows the same call n times.
infixr 8 _^_

_^_ : Order → ℕ → Order
o ^ zero = ≤
o ^ suc n = o ∘ o ^ n

-- A loop that strictly decreases an argument decreases it every time around.
<-iterates : ∀ n → < ^ suc n ≡ <
<-iterates zero = refl
<-iterates (suc n) rewrite <-iterates n = refl

-- A loop that only preserves an argument never decreases it, however often
-- it runs. This is why an idempotent loop needs a strict decrease.
≤-iterates : ∀ n → ≤ ^ n ≡ ≤
≤-iterates zero = refl
≤-iterates (suc n) = ≤-iterates n

≤-never-decreases : ∀ n → ¬ (≤ ^ n ≡ <)
≤-never-decreases n p rewrite ≤-iterates n = ≤≢< p
  where
  ≤≢< : ¬ (≤ ≡ <)
  ≤≢< ()

-- An unknown comparison stays unknown.
⁇-iterates : ∀ n → ⁇ ^ suc n ≡ ⁇
⁇-iterates n = refl

-- Every comparison is idempotent, so a matrix that is idempotent as a whole
-- is the fixed point reached by iterating its loop.
∘-idem : ∀ o → o ∘ o ≡ o
∘-idem ⁇ = refl
∘-idem ≤ = refl
∘-idem < = refl

-- These laws are the algebra of call matrices. They do not prove the
-- size-change principle itself: that every infinite call sequence must contain
-- an infinitely decreasing thread relies on Ramsey's theorem and is assumed.

------------------------------------------------------------------------
-- Cell codes compute composition

-- Matrices store an order as a code: 0 for ⁇, 1 for ≤, 2 for <. The dense
-- composition loop skips zero codes, takes the larger of two nonzero codes
-- for `compose_order`, and keeps a cell's code only when a larger one
-- arrives, which is `best`. Sparse rows pack a column and an order as
-- `(column lsl 2) lor code`, read back with `lsr 2` and `land 3`. The model
-- proves that these code operations agree with `_∘_` and `_⊔_`, that a
-- row of products folded on codes is the code of the folded orders, and
-- that packing reads back the column and the order and keeps columns in
-- order, with `lsl 2`, `lor`, `lsr 2`, and `land 3` taken as `* 4`, `+`,
-- Agda's division by 4, and remainder by 4 on nonnegative columns no larger
-- than `max_int lsr 2`. It does not model the byte strings, the touched-column
-- list of sparse composition, or the size limits. This is not a refinement
-- proof of size_change.ml; the conformance test checks the code laws on
-- every pair of orders.

open import Agda.Builtin.Nat using (_+_; _*_; div-helper; mod-helper)
open import Agda.Builtin.List using (List; []; _∷_)

code : Order → ℕ
code ⁇ = 0
code ≤ = 1
code < = 2

decode : ℕ → Order
decode 0 = ⁇
decode 1 = ≤
decode (suc (suc _)) = <

decode-code : ∀ o → decode (code o) ≡ o
decode-code ⁇ = refl
decode-code ≤ = refl
decode-code < = refl

max : ℕ → ℕ → ℕ
max zero n = n
max (suc m) zero = suc m
max (suc m) (suc n) = suc (max m n)

-- `if left > right then left else right` on two nonzero codes, or zero.
compose-code : ℕ → ℕ → ℕ
compose-code zero right = zero
compose-code (suc left) zero = zero
compose-code (suc left) (suc right) = max (suc left) (suc right)

code-compose : ∀ a b → code (a ∘ b) ≡ compose-code (code a) (code b)
code-compose ⁇ b = refl
code-compose ≤ ⁇ = refl
code-compose ≤ ≤ = refl
code-compose ≤ < = refl
code-compose < ⁇ = refl
code-compose < ≤ = refl
code-compose < < = refl

code-best : ∀ a b → code (a ⊔ b) ≡ max (code a) (code b)
code-best ⁇ b = refl
code-best ≤ ⁇ = refl
code-best ≤ ≤ = refl
code-best ≤ < = refl
code-best < ⁇ = refl
code-best < ≤ = refl
code-best < < = refl

cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
cong f refl = refl

cong₂ : ∀ {A B C : Set} (f : A → B → C) {a b x y} → a ≡ b → x ≡ y → f a x ≡ f b y
cong₂ f refl refl = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q

-- One cell of a composed matrix: the best path through every middle
-- argument, starting from ⁇ as the loop starts from a zero byte.
cell : List Order → List Order → Order
cell (a ∷ as) (b ∷ bs) = (a ∘ b) ⊔ cell as bs
cell _ _ = ⁇

cell-code : List ℕ → List ℕ → ℕ
cell-code (a ∷ as) (b ∷ bs) = max (compose-code a b) (cell-code as bs)
cell-code _ _ = 0

codes : List Order → List ℕ
codes [] = []
codes (o ∷ os) = code o ∷ codes os

-- The code loop computes the code of the composed cell.
cell-codes : ∀ as bs → code (cell as bs) ≡ cell-code (codes as) (codes bs)
cell-codes [] bs = refl
cell-codes (a ∷ as) [] = refl
cell-codes (a ∷ as) (b ∷ bs) =
  trans (code-best (a ∘ b) (cell as bs))
    (cong₂ max (code-compose a b) (cell-codes as bs))

-- Skipping a zero code is sound: an unknown step contributes nothing.
skip-unknown : ∀ o → (⁇ ∘ o) ⊔ ⁇ ≡ ⁇
skip-unknown o = refl

-- Packing a sparse entry.
pack : ℕ → Order → ℕ
pack column o = column * 4 + code o

column-of order-of : ℕ → ℕ
column-of entry = div-helper 0 3 entry 3
order-of entry = mod-helper 0 3 entry 3

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n = cong suc (+-suc m n)

+-zero : ∀ m → m + 0 ≡ m
+-zero zero = refl
+-zero (suc m) = cong suc (+-zero m)

-- `entry lsr 2` reads back the column …
column-acc : ∀ q c o → div-helper q 3 (pack c o) 3 ≡ q + c
column-acc q zero ⁇ = sym (+-zero q)
column-acc q zero ≤ = sym (+-zero q)
column-acc q zero < = sym (+-zero q)
column-acc q (suc c) o = trans (column-acc (suc q) c o) (sym (+-suc q c))

column-pack : ∀ c o → column-of (pack c o) ≡ c
column-pack c o = column-acc 0 c o

-- … and `entry land 3` the order.
order-pack : ∀ c o → decode (order-of (pack c o)) ≡ o
order-pack zero ⁇ = refl
order-pack zero ≤ = refl
order-pack zero < = refl
order-pack (suc c) o = order-pack c o

infix 4 _≤ᴺ_
data _≤ᴺ_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ᴺ n
  s≤s : ∀ {m n} → m ≤ᴺ n → suc m ≤ᴺ suc n

-- Packing keeps columns in order, so the packed row stays sorted for the
-- binary search of `get`.
pack-ordered : ∀ c d o p → suc c ≤ᴺ d → suc (pack c o) ≤ᴺ pack d p
pack-ordered zero (suc d) ⁇ p below = s≤s z≤n
pack-ordered zero (suc d) ≤ p below = s≤s (s≤s z≤n)
pack-ordered zero (suc d) < p below = s≤s (s≤s (s≤s z≤n))
pack-ordered (suc c) (suc d) o p (s≤s below) =
  s≤s (s≤s (s≤s (s≤s (pack-ordered c d o p below))))
