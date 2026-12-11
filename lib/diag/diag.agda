{-# OPTIONS --safe --without-K #-}

module diag where

open import Agda.Builtin.Nat using (Nat)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

data Mode : Set where
  rich compact json : Mode

record Diagnostic : Set where
  constructor diagnostic
  field
    code start length : Nat
    notes : List Nat

-- Presentation is a view: the complete diagnosis remains its source.
record View : Set where
  constructor view
  field
    mode : Mode
    source : Diagnostic

present : Mode → Diagnostic → View
present mode source = view mode source

same-diagnosis : ∀ mode source → View.source (present mode source) ≡ source
same-diagnosis mode source = refl

same-range : ∀ mode source → Diagnostic.start (View.source (present mode source)) ≡ Diagnostic.start source
same-range mode source = refl

data FixAction : Set where
  remove : FixAction
  replace : Nat → List Nat → FixAction

action : List Nat → FixAction
action [] = remove
action (byte ∷ rest) = replace byte rest

empty-removes : action [] ≡ remove
empty-removes = refl

replacement-retains-bytes : ∀ byte rest → action (byte ∷ rest) ≡ replace byte rest
replacement-retains-bytes byte rest = refl

-- This model states preservation of the model and byte origin across views.
-- Native tests cover escaping, ranges, bounds, source ownership, and JSON.
-- Terminal rendering and the handwritten implementation are not refined here.

------------------------------------------------------------------------
-- The hex fallback for invalid UTF-8 keeps every byte

-- `json_text` writes text that is not valid UTF-8 as {"encoding":"bytes",
-- "hex":…}: byte i becomes the digits at 2i and 2i + 1, `byte lsr 4` and
-- `byte land 15`. For non-negative integers those are the quotient and
-- remainder by 16, which the model takes from Agda's builtin `div-helper`
-- and `mod-helper`. Digits are numbers below 16 here; the lowercase digit
-- characters and the JSON string around them are not modelled. This is a
-- proof about the model, not a refinement proof of diag.ml.

open import Agda.Builtin.Nat using (zero; suc; _+_; _*_; div-helper; mod-helper)

cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
cong f refl = refl

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q

+-zero : ∀ m → m + zero ≡ m
+-zero zero = refl
+-zero (suc m) = cong suc (+-zero m)

+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n = cong suc (+-suc m n)

+-assoc : ∀ l m n → (l + m) + n ≡ l + (m + n)
+-assoc zero m n = refl
+-assoc (suc l) m n = cong suc (+-assoc l m n)

infix 4 _≤_ _<_
data _≤_ : Nat → Nat → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

_<_ : Nat → Nat → Set
m < n = suc m ≤ n

≤-+ : ∀ m n → m ≤ m + n
≤-+ zero n = z≤n
≤-+ (suc m) n = s≤s (≤-+ m n)

-- Division with a remainder, as Agda's builtins compute it: the accumulated
-- remainder and quotient account for every unit counted so far. This is
-- the standard library's `div-mod-lemma`.
div-mod : ∀ r q d n →
  r + q * suc (r + n) + d ≡
  mod-helper r (r + n) d n + div-helper q (r + n) d n * suc (r + n)
div-mod r q zero n = +-zero (r + q * suc (r + n))
div-mod r q (suc d) zero rewrite +-zero r =
  trans (+-suc (r + q * suc r) d)
    (div-mod zero (suc q) d r)
div-mod r q (suc d) (suc n) rewrite +-suc r n =
  trans (+-suc (r + q * suc (suc (r + n))) d)
    (div-mod (suc r) q d n)

-- The remainder stays below the divisor.
mod-below : ∀ r d n → mod-helper r (r + n) d n ≤ r + n
mod-below r zero n = ≤-+ r n
mod-below r (suc d) zero rewrite +-zero r = mod-below zero d r
mod-below r (suc d) (suc n) rewrite +-suc r n = mod-below (suc r) d n

high low : Nat → Nat
high byte = div-helper 0 15 byte 15
low byte = mod-helper 0 15 byte 15

-- Every byte is its high digit times 16 plus its low digit …
split : ∀ byte → low byte + high byte * 16 ≡ byte
split byte = sym (div-mod 0 0 byte 15)

-- … and the low digit is a hex digit.
low-digit : ∀ byte → low byte < 16
low-digit byte = s≤s (mod-below 0 byte 15)

-- The high digit of a byte below 256 is a hex digit as well.
*-cancel : ∀ m n → m * 16 < n * 16 → m < n
*-cancel zero (suc n) less = s≤s z≤n
*-cancel (suc m) (suc n) less = s≤s (*-cancel m n (drop 16 less))
  where
  drop : ∀ k {a b} → k + a < k + b → a < b
  drop zero less = less
  drop (suc k) (s≤s less) = drop k less

≤-trans : ∀ {l m n} → l ≤ m → m ≤ n → l ≤ n
≤-trans z≤n q = z≤n
≤-trans (s≤s p) (s≤s q) = s≤s (≤-trans p q)

+-≤ : ∀ m n {k} → m + n ≤ k → n ≤ k
+-≤ zero n below = below
+-≤ (suc m) n (s≤s below) = ≤-step (+-≤ m n below)
  where
  ≤-step : ∀ {a b} → a ≤ b → a ≤ suc b
  ≤-step z≤n = z≤n
  ≤-step (s≤s p) = s≤s (≤-step p)

≡-≤ : ∀ {m n} → m ≡ n → m ≤ n
≡-≤ {zero} refl = z≤n
≡-≤ {suc m} refl = s≤s (≡-≤ {m} refl)

high-digit : ∀ byte → byte < 256 → high byte < 16
high-digit byte below = *-cancel (high byte) 16
  (≤-trans (s≤s (+-≤ (low byte) (high byte * 16) (≡-≤ (split byte)))) below)

-- Encoding a byte as two digits and reading them back.
encode : List Nat → List Nat
encode [] = []
encode (byte ∷ rest) = high byte ∷ low byte ∷ encode rest

decode : List Nat → List Nat
decode (h ∷ l ∷ rest) = (l + h * 16) ∷ decode rest
decode _ = []

data Bytes : List Nat → Set where
  [] : Bytes []
  _∷_ : ∀ {byte rest} → byte < 256 → Bytes rest → Bytes (byte ∷ rest)

decode-encode : ∀ bytes → decode (encode bytes) ≡ bytes
decode-encode [] = refl
decode-encode (byte ∷ rest) =
  trans (cong (_∷ decode (encode rest)) (split byte))
    (cong (byte ∷_) (decode-encode rest))

-- Every digit written is below 16, so each fits one hex character.
data Digits : List Nat → Set where
  [] : Digits []
  _∷_ : ∀ {digit rest} → digit < 16 → Digits rest → Digits (digit ∷ rest)

encode-digits : ∀ bytes → Bytes bytes → Digits (encode bytes)
encode-digits [] [] = []
encode-digits (byte ∷ rest) (below ∷ bytes) =
  high-digit byte below ∷ (low-digit byte ∷ encode-digits rest bytes)

-- So two byte strings with the same hex text are the same bytes.
encode-injective : ∀ xs ys → encode xs ≡ encode ys → xs ≡ ys
encode-injective xs ys same =
  trans (sym (decode-encode xs)) (trans (cong decode same) (decode-encode ys))
