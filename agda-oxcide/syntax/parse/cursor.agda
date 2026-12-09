{-# OPTIONS --safe --without-K #-}

module cursor where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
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

-- This models the column rule only. Token visibility inside parentheses,
-- explicit separators, and the cursor's resource limits are covered by the
-- executable cases beside the implementation, not by these laws.
