{-# OPTIONS --safe --without-K #-}

module mixfix where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)

------------------------------------------------------------------------
-- Holes of an operator name

-- A name alternates holes and name parts, so n parts enclose n ∸ 1 inner
-- holes; a leading and a trailing hole are counted separately.

⌊_⌋ : Bool → ℕ
⌊ false ⌋ = 0
⌊ true ⌋ = 1

holes : (leading trailing : Bool) (parts : ℕ) → ℕ
holes l t zero = 0
holes l t (suc n) = n + ⌊ l ⌋ + ⌊ t ⌋

_ : holes true true 1 ≡ 2 -- _+_
_ = refl

_ : holes false true 3 ≡ 3 -- if_then_else_
_ = refl

_ : holes false false 2 ≡ 1 -- [_]
_ = refl

+-zero : ∀ n → n + 0 ≡ n
+-zero zero = refl
+-zero (suc n) rewrite +-zero n = refl

-- A closed operator takes exactly its inner holes.
closed-holes : ∀ n → holes false false (suc n) ≡ n
closed-holes n rewrite +-zero n | +-zero n = refl

+-one : ∀ n → n + 1 ≡ suc n
+-one zero = refl
+-one (suc n) rewrite +-one n = refl

-- An infix operator takes two more arguments than the closed operator with
-- the same parts: its two outer operands.
infix-holes : ∀ n → holes true true (suc n) ≡ suc (suc (holes false false (suc n)))
infix-holes n rewrite +-zero n | +-zero n | +-one n | +-one n = refl

------------------------------------------------------------------------
-- Operands admitted by precedence

data Associativity : Set where
  left right non : Associativity

infix 4 _≤ᵇ_

_≤ᵇ_ : ℕ → ℕ → Bool
zero ≤ᵇ n = true
suc m ≤ᵇ zero = false
suc m ≤ᵇ suc n = m ≤ᵇ n

-- The least level an operator needs to appear as the right operand of an
-- infix operator at level ℓ.
right-minimum : Associativity → ℕ → ℕ
right-minimum right ℓ = ℓ
right-minimum left ℓ = suc ℓ
right-minimum non ℓ = suc ℓ

admits : (minimum level : ℕ) → Bool
admits minimum level = minimum ≤ᵇ level

≤ᵇ-refl : ∀ n → (n ≤ᵇ n) ≡ true
≤ᵇ-refl zero = refl
≤ᵇ-refl (suc n) = ≤ᵇ-refl n

suc-≰ : ∀ n → (suc n ≤ᵇ n) ≡ false
suc-≰ zero = refl
suc-≰ (suc n) = suc-≰ n

-- x ∙ y ∙ z groups to the right exactly for right-associative operators.
right-chains : ∀ ℓ → admits (right-minimum right ℓ) ℓ ≡ true
right-chains = ≤ᵇ-refl

left-stops : ∀ ℓ → admits (right-minimum left ℓ) ℓ ≡ false
left-stops = suc-≰

non-stops : ∀ ℓ → admits (right-minimum non ℓ) ℓ ≡ false
non-stops = suc-≰

≤ᵇ-step : ∀ ℓ k → (ℓ ≤ᵇ ℓ + k) ≡ true
≤ᵇ-step zero k = refl
≤ᵇ-step (suc ℓ) k = ≤ᵇ-step ℓ k

-- A strictly tighter operator is always admitted as an operand.
tighter-admitted : ∀ a ℓ k → admits (right-minimum a ℓ) (suc (ℓ + k)) ≡ true
tighter-admitted right ℓ k = ≤ᵇ-trans-suc ℓ k
  where
  ≤ᵇ-trans-suc : ∀ ℓ k → (ℓ ≤ᵇ suc (ℓ + k)) ≡ true
  ≤ᵇ-trans-suc zero k = refl
  ≤ᵇ-trans-suc (suc ℓ) k = ≤ᵇ-trans-suc ℓ k
tighter-admitted left ℓ k = ≤ᵇ-step ℓ k
tighter-admitted non ℓ k = ≤ᵇ-step ℓ k

-- Admission is monotone: a looser bound admits whatever a tighter one does.
≤ᵇ-weaken : ∀ m n → (suc m ≤ᵇ n) ≡ true → (m ≤ᵇ n) ≡ true
≤ᵇ-weaken zero n p = refl
≤ᵇ-weaken (suc m) (suc n) p = ≤ᵇ-weaken m n p

------------------------------------------------------------------------
-- The three forms of a level

-- An operator of a level is used in one of five ways. At the top of one
-- expression, operators of one level must all belong to one form: prefix
-- operators and right-associative ones to the right form, postfix operators
-- and left-associative ones to the left form, and a non-associative operator
-- stands alone.
data Use : Set where
  prefix postfix infixˡ infixʳ infixⁿ : Use

data Form : Set where
  rightward leftward alone : Form

form : Use → Form
form prefix = rightward
form infixʳ = rightward
form postfix = leftward
form infixˡ = leftward
form infixⁿ = alone

-- May two operators of one level meet at the top of an expression?
together : Form → Form → Bool
together rightward rightward = true
together leftward leftward = true
together rightward leftward = false
together rightward alone = false
together leftward rightward = false
together leftward alone = false
together alone f = false

together-sym : ∀ f g → together f g ≡ together g f
together-sym rightward rightward = refl
together-sym rightward leftward = refl
together-sym rightward alone = refl
together-sym leftward rightward = refl
together-sym leftward leftward = refl
together-sym leftward alone = refl
together-sym alone rightward = refl
together-sym alone leftward = refl
together-sym alone alone = refl

-- Operators that meet belong to the same form, so an expression never has
-- to choose between grouping to the left and to the right.
together-same : ∀ f g → together f g ≡ true → f ≡ g
together-same rightward rightward p = refl
together-same leftward leftward p = refl

-- A non-associative operator meets nothing at its level, itself included:
-- x ≡ y ≡ z has no reading.
alone-apart : ∀ (u : Use) → together (form infixⁿ) (form u) ≡ false
alone-apart u = refl

-- A prefix operator is never the operand of a left-associative operator of
-- its level, on either side, and a postfix operator never that of a
-- right-associative one.
prefix-apart : together (form prefix) (form infixˡ) ≡ false
prefix-apart = refl

postfix-apart : together (form postfix) (form infixʳ) ≡ false
postfix-apart = refl

------------------------------------------------------------------------
-- Sections

-- Leaving the first hole of an infix operator open leaves a prefix operator;
-- leaving the last open leaves a postfix operator.
data Side : Set where
  before after : Side

open-hole : Side → Use
open-hole before = prefix
open-hole after = postfix

-- So a section with its first hole open reaches over right-associative
-- operators of its level, as in (_∘ f ∘ g), whatever the associativity of
-- the operator it was made from …
before-rightward : together (form (open-hole before)) (form infixʳ) ≡ true
before-rightward = refl

-- … and one with its last hole open continues a left-associative chain, as
-- in (a + b +_), and nothing else.
after-leftward : together (form (open-hole after)) (form infixˡ) ≡ true
after-leftward = refl

sections-apart : together (form (open-hole before)) (form (open-hole after)) ≡ false
sections-apart = refl

------------------------------------------------------------------------
-- Two parts joined around an open hole

-- A token such as ,_] is two parts of [_,_] written with the hole between
-- them left open. It is read as three tokens: the first part, a mark that
-- stands in the hole, and the second part. Each of the three remembers the
-- position of the token it came from, so that a sequence that cannot be read
-- is reported where it was written.

data Token : Set where
  plain joined : Token

infixr 5 _∷_

data List (A : Set) : Set where
  [] : List A
  _∷_ : A → List A → List A

length : ∀ {A} → List A → ℕ
length [] = 0
length (x ∷ xs) = suc (length xs)

------------------------------------------------------------------------
-- Output arguments retain source order when built from the right.

data ArgumentRange (A : Set) : Set where
  empty : ArgumentRange A
  _▻_ : ArgumentRange A → A → ArgumentRange A

append-one : ∀ {A} → List A → A → List A
append-one [] x = x ∷ []
append-one (x ∷ xs) y = x ∷ append-one xs y

infixr 5 _++_
_++_ : ∀ {A} → List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

in-source-order : ∀ {A} → ArgumentRange A → List A
in-source-order empty = []
in-source-order (earlier ▻ last) = append-one (in-source-order earlier) last

from-right : ∀ {A} → ArgumentRange A → List A → List A
from-right empty suffix = suffix
from-right (earlier ▻ last) suffix = from-right earlier (last ∷ suffix)

append-one-++ : ∀ {A} (xs : List A) x suffix →
  xs ++ (x ∷ suffix) ≡ append-one xs x ++ suffix
append-one-++ [] x suffix = refl
append-one-++ (y ∷ ys) x suffix rewrite append-one-++ ys x suffix = refl

from-right-order : ∀ {A} (range : ArgumentRange A) suffix →
  from-right range suffix ≡ in-source-order range ++ suffix
from-right-order empty suffix = refl
from-right-order (earlier ▻ last) suffix
  rewrite from-right-order earlier (last ∷ suffix) =
  append-one-++ (in-source-order earlier) last suffix

------------------------------------------------------------------------

-- The remembered positions of the expanded sequence, counting from i.
expand : ℕ → List Token → List ℕ
expand i [] = []
expand i (plain ∷ ts) = i ∷ expand (suc i) ts
expand i (joined ∷ ts) = i ∷ i ∷ i ∷ expand (suc i) ts

joins : List Token → ℕ
joins [] = 0
joins (plain ∷ ts) = joins ts
joins (joined ∷ ts) = suc (joins ts)

+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n rewrite +-suc m n = refl

-- Each joined token adds two tokens, and nothing else changes.
expand-length : ∀ i ts →
                length (expand i ts) ≡ length ts + (joins ts + joins ts)
expand-length i [] = refl
expand-length i (plain ∷ ts) rewrite expand-length (suc i) ts = refl
expand-length i (joined ∷ ts)
  rewrite expand-length (suc i) ts
        | +-suc (joins ts) (joins ts)
        | +-suc (length ts) (suc (joins ts + joins ts))
        | +-suc (length ts) (joins ts + joins ts) = refl

infix 4 _≤_

data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

≤-refl : ∀ n → n ≤ n
≤-refl zero = z≤n
≤-refl (suc n) = s≤s (≤-refl n)

≤-step : ∀ {m n} → m ≤ n → m ≤ suc n
≤-step z≤n = z≤n
≤-step (s≤s p) = s≤s (≤-step p)

≤-+ : ∀ m n → m ≤ m + n
≤-+ zero n = z≤n
≤-+ (suc m) n = s≤s (≤-+ m n)

-- A position p of a sequence that starts at lo and ends before hi.
record Between (lo hi p : ℕ) : Set where
  constructor _,_
  field
    lower : lo ≤ p
    upper : suc p ≤ hi

data All (P : ℕ → Set) : List ℕ → Set where
  [] : All P []
  _∷_ : ∀ {p ps} → P p → All P ps → All P (p ∷ ps)

≤-pred : ∀ {m n} → suc m ≤ n → m ≤ n
≤-pred (s≤s p) = ≤-step p

lower-step : ∀ {lo hi ps} → All (Between (suc lo) hi) ps → All (Between lo hi) ps
lower-step [] = []
lower-step ((l , u) ∷ ps) = (≤-pred l , u) ∷ lower-step ps

-- The first token of a sequence of 1 + n tokens that starts at i.
first : ∀ i n → Between i (i + suc n) i
first i n rewrite +-suc i n = ≤-refl i , s≤s (≤-+ i n)

-- Every remembered position is a position of the sequence as it was given.
expand-within : ∀ i ts → All (Between i (i + length ts)) (expand i ts)
expand-within i [] = []
expand-within i (plain ∷ ts) = first i (length ts) ∷ rest
  where
  rest : All (Between i (i + suc (length ts))) (expand (suc i) ts)
  rest rewrite +-suc i (length ts) = lower-step (expand-within (suc i) ts)
expand-within i (joined ∷ ts) =
  first i (length ts) ∷ first i (length ts) ∷ first i (length ts) ∷ rest
  where
  rest : All (Between i (i + suc (length ts))) (expand (suc i) ts)
  rest rewrite +-suc i (length ts) = lower-step (expand-within (suc i) ts)

-- The native resolver uses floating-point levels and backtracks over
-- candidate notations within a step budget; neither is modeled here. Nor is
-- it proved that the resolver accepts exactly the expressions of this
-- grammar: the executable cases compare it with the reference
-- implementation on each combination above.
