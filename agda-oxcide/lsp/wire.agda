{-# OPTIONS --safe --without-K #-}

module wire where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A message sent to the client is cut to a byte budget, and the cut never
-- falls inside an encoded scalar. A text is modelled by its scalars; a scalar
-- written w takes suc w bytes, so every scalar takes at least one.

infixr 5 _++_

_++_ : List ℕ → List ℕ → List ℕ
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

-- The number of bytes of a text.
bytes : List ℕ → ℕ
bytes [] = 0
bytes (w ∷ ws) = suc w + bytes ws

-- What is left of a budget after a scalar, if the scalar fits.
infix 6 _∸?_

_∸?_ : ℕ → ℕ → Maybe ℕ
zero ∸? w = nothing
suc b ∸? zero = just b
suc b ∸? suc w = b ∸? w

-- Keep whole scalars while they fit.
bounded : ℕ → List ℕ → List ℕ
bounded b [] = []
bounded b (w ∷ ws) with b ∸? w
... | just rest = w ∷ bounded rest ws
... | nothing = []

------------------------------------------------------------------------
-- The remainder is exact

∸?-sound : ∀ b w {rest} → b ∸? w ≡ just rest → b ≡ suc w + rest
∸?-sound (suc b) zero refl = refl
∸?-sound (suc b) (suc w) p rewrite ∸?-sound b w p = refl

∸?-complete : ∀ w rest → (suc w + rest) ∸? w ≡ just rest
∸?-complete zero rest = refl
∸?-complete (suc w) rest = ∸?-complete w rest

------------------------------------------------------------------------
-- The cut text never exceeds the budget

infix 4 _≤_

data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

+-monoʳ-≤ : ∀ k {m n} → m ≤ n → k + m ≤ k + n
+-monoʳ-≤ zero m≤n = m≤n
+-monoʳ-≤ (suc k) m≤n = s≤s (+-monoʳ-≤ k m≤n)

bounded-≤ : ∀ b ws → bytes (bounded b ws) ≤ b
bounded-≤ b [] = z≤n
bounded-≤ b (w ∷ ws) with b ∸? w in eq
... | nothing = z≤n
... | just rest rewrite ∸?-sound b w eq = s≤s (+-monoʳ-≤ w (bounded-≤ rest ws))

------------------------------------------------------------------------
-- The cut text is a prefix: nothing is reordered, replaced, or split

data Prefix : List ℕ → List ℕ → Set where
  prefix : ∀ xs ys → Prefix xs (xs ++ ys)

extend : ∀ w {xs ws} → Prefix xs ws → Prefix (w ∷ xs) (w ∷ ws)
extend w (prefix xs ys) = prefix (w ∷ xs) ys

bounded-prefix : ∀ b ws → Prefix (bounded b ws) ws
bounded-prefix b [] = prefix [] []
bounded-prefix b (w ∷ ws) with b ∸? w
... | nothing = prefix [] (w ∷ ws)
... | just rest = extend w (bounded-prefix rest ws)

------------------------------------------------------------------------
-- A text that fits is sent whole

+-assoc : ∀ l m n → (l + m) + n ≡ l + (m + n)
+-assoc zero m n = refl
+-assoc (suc l) m n rewrite +-assoc l m n = refl

bounded-fits : ∀ ws slack → bounded (bytes ws + slack) ws ≡ ws
bounded-fits [] slack = refl
bounded-fits (w ∷ ws) slack
  rewrite +-assoc w (bytes ws) slack
        | ∸?-complete w (bytes ws + slack)
        | bounded-fits ws slack = refl

-- A scalar that does not fit ends the text there, even if a later, narrower
-- scalar would fit: the result is a prefix, not a selection.
_ : bounded 3 (0 ∷ 3 ∷ 0 ∷ []) ≡ 0 ∷ []
_ = refl

-- The model takes the scalar boundaries as given. That the implementation
-- finds them by skipping UTF-8 continuation bytes, and that it is given valid
-- UTF-8, are covered by the executable cases.
