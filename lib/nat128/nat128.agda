{-# OPTIONS --safe --without-K #-}
module nat128 where

open import Agda.Builtin.Bool
open import Agda.Builtin.Equality
open import Agda.Builtin.Maybe
open import Agda.Builtin.Nat

checked : Nat → Nat → Maybe Nat
checked limit n with n < limit
... | true = just n
... | false = nothing

exact : ∀ limit n → (n < limit) ≡ true → checked limit n ≡ just n
exact limit n p with n < limit
... | true = refl
... | false with p
...   | ()

overflow : ∀ limit n → (n < limit) ≡ false → checked limit n ≡ nothing
overflow limit n p with n < limit
... | false = refl
... | true with p
...   | ()

-- Restoring division, as in div_mod. Append one bit at the low end
-- of the prefix already read, starting with the most significant bit.
-- The same invariant covers leading zeroes and arbitrary input widths.
module Division where
  infixl 5 _▻_

  data Bits : Set where
    start : Bits
    _▻_ : Bits → Bool → Bits

  shift : Nat → Bool → Nat
  shift zero false = 0
  shift zero true = 1
  shift (suc n) b = suc (suc (shift n b))

  value : Bits → Nat
  value start = 0
  value (xs ▻ b) = shift (value xs) b

  -- A prefix of width w has capacity 2^w.
  capacity : Bits → Nat
  capacity start = 1
  capacity (xs ▻ b) = shift (capacity xs) false

  record State : Set where
    constructor pair
    field
      quotient remainder : Nat
  open State

  step : Nat → State → Bool → State
  step d (pair q r) b with shift r b < d
  ... | true = pair (shift q false) (shift r b)
  ... | false = pair (shift q true) (shift r b - d)

  scan : Nat → Bits → State
  scan d start = pair 0 0
  scan d (xs ▻ b) = step d (scan d xs) b

  divide : Bits → Nat → Maybe State
  divide xs zero = nothing
  divide xs (suc d) = just (scan (suc d) xs)

  record Valid (d : Nat) (xs : Bits) (s : State) : Set where
    constructor valid
    field
      reconstruct : value xs ≡ quotient s * d + remainder s
      reduced : (remainder s < d) ≡ true
      fits : (quotient s < capacity xs) ≡ true

  -- Doubling and appending either bit preserves a strict upper bound
  -- when the bound is doubled too.
  shift-bound : ∀ n k b → (n < k) ≡ true → (shift n b < shift k false) ≡ true
  shift-bound zero (suc k) false h = refl
  shift-bound zero (suc k) true h = refl
  shift-bound (suc n) (suc k) b h = shift-bound n k b h

  prefix-fits : ∀ xs → (value xs < capacity xs) ≡ true
  prefix-fits start = refl
  prefix-fits (xs ▻ b) = shift-bound (value xs) (capacity xs) b (prefix-fits xs)

  +-suc : ∀ x y → x + suc y ≡ suc (x + y)
  +-suc zero y = refl
  +-suc (suc x) y rewrite +-suc x y = refl

  assoc : ∀ x y z → (x + y) + z ≡ x + (y + z)
  assoc zero y z = refl
  assoc (suc x) y z rewrite assoc x y z = refl

  swap : ∀ x y z → x + (y + z) ≡ y + (x + z)
  swap zero y z = refl
  swap (suc x) y z rewrite +-suc y (x + z) | swap x y z = refl

  distribute : ∀ x y d → (x + y) * d ≡ x * d + y * d
  distribute zero y d = refl
  distribute (suc x) y d rewrite distribute x y d | assoc d (x * d) (y * d) = refl

  double : ∀ x → shift x false ≡ x + x
  double zero = refl
  double (suc x) rewrite +-suc x x | double x = refl

  set-bit : ∀ x → shift x true ≡ suc (shift x false)
  set-bit zero = refl
  set-bit (suc x) rewrite set-bit x = refl

  shift-sum : ∀ x y b → shift (x + y) b ≡ (x + x) + shift y b
  shift-sum zero y b = refl
  shift-sum (suc x) y b rewrite +-suc x x | shift-sum x y b = refl

  -- Before subtraction, the new prefix is the doubled quotient times
  -- the divisor plus the shifted remainder.
  advance : ∀ x q d r b → x ≡ q * d + r →
    shift x b ≡ shift q false * d + shift r b
  advance x q d r b refl rewrite double q | distribute q q d = shift-sum (q * d) r b

  restore : ∀ n d → (n < d) ≡ false → d + (n - d) ≡ n
  restore n zero h = refl
  restore (suc n) (suc d) h rewrite restore n d h = refl

  subtract-once : ∀ n d k → (n < d) ≡ false → (n < d + k) ≡ true →
    (n - d < k) ≡ true
  subtract-once n zero k h p = p
  subtract-once (suc n) (suc d) k h p = subtract-once n d k h p

  -- Subtracting d from the remainder pays for setting the quotient bit.
  adjust : ∀ x q d n → x ≡ shift q false * d + n → (n < d) ≡ false →
    x ≡ shift q true * d + (n - d)
  adjust x q d n p h
    rewrite set-bit q | assoc d (shift q false * d) (n - d)
          | swap d (shift q false * d) (n - d) | restore n d h = p

  reduced-after : ∀ r d b → (r < d) ≡ true → (shift r b < d) ≡ false →
    (shift r b - d < d) ≡ true
  reduced-after r d b p h with shift-bound r d b p
  ... | bound rewrite double d = subtract-once (shift r b) d d h bound

  step-valid : ∀ d xs s b → Valid d xs s → Valid d (xs ▻ b) (step d s b)
  step-valid d xs (pair q r) b (valid eq lt fit) with shift r b < d in cmp
  ... | true = valid (advance (value xs) q d r b eq) cmp
    (shift-bound q (capacity xs) false fit)
  ... | false = valid (adjust (value (xs ▻ b)) q d (shift r b) (advance (value xs) q d r b eq) cmp)
    (reduced-after r d b lt cmp) (shift-bound q (capacity xs) true fit)

  invariant : ∀ d xs → Valid (suc d) xs (scan (suc d) xs)
  invariant d start = valid refl refl refl
  invariant d (xs ▻ b) = step-valid (suc d) xs (scan (suc d) xs) b (invariant d xs)

  correct : ∀ xs d s → divide xs d ≡ just s → Valid d xs s
  correct xs (suc d) ._ refl = invariant d xs

  only-zero : ∀ xs d → divide xs d ≡ nothing → d ≡ 0
  only-zero xs zero h = refl

  -- div_mod ignores the carry from multiply_add remainder 2 bit.
  -- Even before subtraction, the shifted remainder fits in the width
  -- of the consumed prefix, hence in the full input buffer.
  loosen : ∀ n k → (n < k) ≡ true → (n < suc k) ≡ true
  loosen zero k p = refl
  loosen (suc n) (suc k) p = loosen n k p

  drop-left : ∀ a r k → (a + r < k) ≡ true → (r < k) ≡ true
  drop-left zero r k p = p
  drop-left (suc a) r (suc k) p = loosen r k (drop-left a r k p)

  remainder-fits : ∀ d xs s → Valid d xs s → (remainder s < capacity xs) ≡ true
  remainder-fits d xs (pair q r) (valid eq lt fit) with prefix-fits xs
  ... | bound rewrite eq = drop-left (q * d) r (capacity xs) bound

  no-lost-carry : ∀ d xs b →
    checked (capacity (xs ▻ b)) (shift (remainder (scan (suc d) xs)) b) ≡
    just (shift (remainder (scan (suc d) xs)) b)
  no-lost-carry d xs b =
    exact (capacity (xs ▻ b)) _ (shift-bound _ (capacity xs) b
      (remainder-fits (suc d) xs _ (invariant d xs)))

  example : divide (start ▻ true ▻ true ▻ false ▻ true) 3 ≡ just (pair 4 1)
  example = refl
