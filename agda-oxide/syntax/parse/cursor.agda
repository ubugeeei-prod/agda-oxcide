{-# OPTIONS --safe --without-K #-}

module cursor where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; false; true)
open import Agda.Builtin.Equality using (_≡_; refl)

data ⊥ : Set where

infix 3 ¬_

¬_ : Set → Set
¬ A = A → ⊥

-- The first token of a line continues the current item, starts a sibling item,
-- or closes the block. Only its column and the block column decide.
data Layout : Set where
  continue sibling close : Layout

classify : (block column : ℕ) → Layout
classify zero zero = sibling
classify zero (suc c) = continue
classify (suc b) zero = close
classify (suc b) (suc c) = classify b c

-- A line at the block column starts a sibling item.
≡-column⇒sibling : ∀ c → classify c c ≡ sibling
≡-column⇒sibling zero = refl
≡-column⇒sibling (suc c) = ≡-column⇒sibling c

-- A strictly deeper line continues the current item.
>-column⇒continue : ∀ b k → classify b (b + suc k) ≡ continue
>-column⇒continue zero k = refl
>-column⇒continue (suc b) k = >-column⇒continue b k

-- A strictly shallower line closes the block.
<-column⇒close : ∀ c k → classify (c + suc k) c ≡ close
<-column⇒close zero k = refl
<-column⇒close (suc c) k = <-column⇒close c k

-- The outcomes are exclusive.
sibling≢continue : ¬ (sibling ≡ continue)
sibling≢continue ()

sibling≢close : ¬ (sibling ≡ close)
sibling≢close ()

continue≢close : ¬ (continue ≡ close)
continue≢close ()

-- A line that closes an inner block at column c + suc k is not deeper than the
-- enclosing block at column c or less: closing is inherited outwards. Here the
-- line sits exactly on the outer block's column, where it starts a sibling.
closes-inner-starts-outer : ∀ c k →
  classify (c + suc k) c ≡ close → classify c c ≡ sibling
closes-inner-starts-outer c k _ = ≡-column⇒sibling c

------------------------------------------------------------------------
-- A packed entry reserves the high half for the first token of a line.
-- The implementation uses 2³¹ as the boundary and reads the high bit as sign.

data Entry : Set where
  entry : ℕ → Bool → Entry

encode : ℕ → Entry → ℕ
encode boundary (entry token false) = token
encode boundary (entry token true) = boundary + token

step : Entry → Entry
step (entry token false) = entry (suc token) false
step (entry token true) = entry token true

decode : ℕ → ℕ → Entry
decode zero word = entry word true
decode (suc boundary) zero = entry zero false
decode (suc boundary) (suc word) = step (decode boundary word)

step-≡ : ∀ {x y} → x ≡ y → step x ≡ step y
step-≡ refl = refl

infix 4 _<_
data _<_ : ℕ → ℕ → Set where
  zero<suc : ∀ {n} → zero < suc n
  suc<suc : ∀ {m n} → m < n → suc m < suc n

decode-low : ∀ {token boundary} → token < boundary →
  decode boundary token ≡ entry token false
decode-low zero<suc = refl
decode-low (suc<suc smaller) = step-≡ (decode-low smaller)

decode-high : ∀ boundary token →
  decode boundary (boundary + token) ≡ entry token true
decode-high zero token = refl
decode-high (suc boundary) token = step-≡ (decode-high boundary token)

decode-encode : ∀ {token boundary} starts-line → token < boundary →
  decode boundary (encode boundary (entry token starts-line)) ≡
  entry token starts-line
decode-encode false smaller = decode-low smaller
decode-encode {token} {boundary} true _ = decode-high boundary token

-- Native cases exercise the finite-width representation, token visibility,
-- explicit separators, the EOF sentinel, and the cursor's resource limits.
