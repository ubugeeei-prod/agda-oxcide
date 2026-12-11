{-# OPTIONS --safe --without-K #-}

module json_rpc where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Sigma using (Σ; _,_)

-- A transport is one byte stream carrying message after message. Each
-- message is framed by a header that declares the byte length of its body.
-- The header is modelled as one cell holding that length; bodies are bytes.

infixr 2 _×_

_×_ : Set → Set → Set
A × B = Σ A (λ _ → B)

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q

cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
cong f refl = refl

cong₂ : ∀ {A B C : Set} (f : A → B → C) {x y u v} →
  x ≡ y → u ≡ v → f x u ≡ f y v
cong₂ f refl refl = refl

infixr 5 _++_

_++_ : ∀ {A : Set} → List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

length : List ℕ → ℕ
length [] = zero
length (_ ∷ xs) = suc (length xs)

Bytes : Set
Bytes = List ℕ

------------------------------------------------------------------------
-- Taking a body of a declared length

attach : ℕ → Maybe (Bytes × Bytes) → Maybe (Bytes × Bytes)
attach b nothing = nothing
attach b (just (body , rest)) = just (b ∷ body , rest)

-- split n s takes exactly n bytes from s, or fails if s ends first.
split : ℕ → Bytes → Maybe (Bytes × Bytes)
split zero s = just ([] , s)
split (suc n) [] = nothing
split (suc n) (b ∷ s) = attach b (split n s)

-- A body of the declared length is returned whole, whatever follows it.
split-++ : ∀ body rest → split (length body) (body ++ rest) ≡ just (body , rest)
split-++ [] rest = refl
split-++ (b ∷ body) rest = cong (attach b) (split-++ body rest)

-- What split returns has exactly the declared length, and together with
-- the remainder it is the input: no byte is dropped, added, or reordered.
split-exact : ∀ n s {body rest} → split n s ≡ just (body , rest) →
  (length body ≡ n) × (body ++ rest ≡ s)
split-exact zero s refl = refl , refl
split-exact (suc n) (b ∷ s) p with split n s in q
split-exact (suc n) (b ∷ s) refl | just (body , rest) with split-exact n s q
... | exact , whole = cong suc exact , cong (λ xs → b ∷ xs) whole

-- A stream that ends before the declared length is an error, never a short
-- body.
split-short : ∀ s k → split (length s + suc k) s ≡ nothing
split-short [] k = refl
split-short (b ∷ s) k = cong (attach b) (split-short s k)

------------------------------------------------------------------------
-- Reading one frame

frame : Bytes → Bytes
frame body = length body ∷ body

data Reading : Set where
  end : Reading -- the stream ended at a frame boundary
  broken : Reading -- the stream ended inside a frame
  message : (body rest : Bytes) → Reading

deliver : Maybe (Bytes × Bytes) → Reading
deliver nothing = broken
deliver (just (body , rest)) = message body rest

read : Bytes → Reading
read [] = end
read (n ∷ s) = deliver (split n s)

-- Reading what was written returns the body and leaves the next frame.
read-frame : ∀ body rest → read (frame body ++ rest) ≡ message body rest
read-frame body rest = cong deliver (split-++ body rest)

-- A successful read consumed one frame exactly: the stream was that body
-- under its own length, followed by the untouched rest.
read-exact : ∀ s {body rest} → read s ≡ message body rest →
  s ≡ frame body ++ rest
read-exact (n ∷ s) p with split n s in q
read-exact (n ∷ s) refl | just (body , rest) with split-exact n s q
... | exact , whole = cong₂ _∷_ (sym exact) (sym whole)

-- The end of the transport is reported only between frames.
read-end : ∀ s → read s ≡ end → s ≡ []
read-end [] p = refl
read-end (n ∷ s) p with split n s
read-end (n ∷ s) () | nothing
read-end (n ∷ s) () | just (body , rest)

-- A truncated body is reported as broken.
read-truncated : ∀ body k → read (length body + suc k ∷ body) ≡ broken
read-truncated body k = cong deliver (split-short body k)

------------------------------------------------------------------------
-- A stream of frames splits in one way only

encode : List Bytes → Bytes
encode [] = []
encode (body ∷ bodies) = frame body ++ encode bodies

message-injective : ∀ {b c r s} → message b r ≡ message c s → (b ≡ c) × (r ≡ s)
message-injective refl = refl , refl

-- Two sequences of bodies that produce the same bytes are the same
-- sequence: the reader has no choice about where a message ends.
encode-injective : ∀ bs cs → encode bs ≡ encode cs → bs ≡ cs
encode-injective [] [] p = refl
encode-injective (b ∷ bs) (c ∷ cs) p
  with message-injective
    (trans (sym (read-frame b (encode bs)))
      (trans (cong read p) (read-frame c (encode cs))))
... | same , rest = cong₂ _∷_ same (encode-injective bs cs rest)

------------------------------------------------------------------------
-- Envelopes

-- A request carries an identity; a notification does not.
data Envelope : Set where
  request : ℕ → Envelope
  notification : Envelope

reply-id : Envelope → Maybe ℕ
reply-id (request id) = just id
reply-id notification = nothing

-- Only a notification goes unanswered, and a reply names its request.
no-reply⇒notification : ∀ m → reply-id m ≡ nothing → m ≡ notification
no-reply⇒notification notification p = refl

reply-id-injective : ∀ m n {id} →
  reply-id m ≡ just id → reply-id n ≡ just id → m ≡ n
reply-id-injective (request i) (request .i) refl refl = refl

-- The header here is already a number. Parsing the header text (CRLF,
-- field and byte limits, duplicate or missing lengths, the character
-- encoding parameter), channel input and output, and JSON bodies are not
-- modelled. This is not a refinement proof of the OxCaml transport. The
-- decimal Content-Length value and its budget guard are modelled below.

------------------------------------------------------------------------
-- Content-Length digits under a byte budget

-- `content_length` reads decimal digits into `length` and, before each step
-- `length * 10 + digit`, rejects it when
--   length > max / 10 || (length = max / 10 && digit > max mod 10).
-- The model takes the budget as its quotient q and remainder r by ten, which
-- is what `/` and `mod` compute for a nonnegative budget, and shows that the
-- guard accepts exactly the steps that stay within the budget. The value
-- therefore never exceeds the budget and the native multiplication cannot
-- overflow.

open import Agda.Builtin.Nat using (_*_) renaming (_<_ to _<ᵇ_; _==_ to _≡ᵇ_)
open import Agda.Builtin.Bool using (Bool; true; false)

infix 4 _≤_
data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

data ⊥ : Set where

≤-refl : ∀ n → n ≤ n
≤-refl zero = z≤n
≤-refl (suc n) = s≤s (≤-refl n)

≤-trans : ∀ {l m n} → l ≤ m → m ≤ n → l ≤ n
≤-trans z≤n m≤n = z≤n
≤-trans (s≤s l≤m) (s≤s m≤n) = s≤s (≤-trans l≤m m≤n)

≤-step : ∀ {m n} → m ≤ n → m ≤ suc n
≤-step z≤n = z≤n
≤-step (s≤s m≤n) = s≤s (≤-step m≤n)

≤-+ʳ : ∀ m n → m ≤ m + n
≤-+ʳ zero n = z≤n
≤-+ʳ (suc m) n = s≤s (≤-+ʳ m n)

+-monoʳ : ∀ k {m n} → m ≤ n → k + m ≤ k + n
+-monoʳ zero m≤n = m≤n
+-monoʳ (suc k) m≤n = s≤s (+-monoʳ k m≤n)

+-zero : ∀ m → m + zero ≡ m
+-zero zero = refl
+-zero (suc m) = cong suc (+-zero m)

+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n = cong suc (+-suc m n)

+-comm : ∀ m n → m + n ≡ n + m
+-comm zero n = sym (+-zero n)
+-comm (suc m) n = trans (cong suc (+-comm m n)) (sym (+-suc n m))

≡-≤ : ∀ {m n} → m ≡ n → m ≤ n
≡-≤ {m} refl = ≤-refl m

*-mono : ∀ {l q} k → l ≤ q → l * k ≤ q * k
*-mono {q = q} k z≤n = z≤n
*-mono k (s≤s l≤q) = +-monoʳ k (*-mono k l≤q)

≤-irrefl : ∀ {n} → suc n ≤ n → ⊥
≤-irrefl (s≤s below) = ≤-irrefl below

-- A low digit below ten never reaches the next multiple of ten.
digit-below : ∀ a d → suc d ≤ 10 → suc (a + d) ≤ 10 + a
digit-below a d below =
  ≤-trans (≡-≤ (sym (+-suc a d)))
    (≤-trans (+-monoʳ a below) (≡-≤ (+-comm a 10)))

-- Booleans from the builtin comparisons.
<ᵇ-sound : ∀ m n → (m <ᵇ n) ≡ true → suc m ≤ n
<ᵇ-sound zero (suc n) refl = s≤s z≤n
<ᵇ-sound (suc m) (suc n) less = s≤s (<ᵇ-sound m n less)

<ᵇ-false : ∀ m n → (m <ᵇ n) ≡ false → n ≤ m
<ᵇ-false m zero refl = z≤n
<ᵇ-false (suc m) (suc n) more = s≤s (<ᵇ-false m n more)

≡ᵇ-sound : ∀ m n → (m ≡ᵇ n) ≡ true → m ≡ n
≡ᵇ-sound zero zero refl = refl
≡ᵇ-sound (suc m) (suc n) same = cong suc (≡ᵇ-sound m n same)

≡ᵇ-refl : ∀ n → (n ≡ᵇ n) ≡ true
≡ᵇ-refl zero = refl
≡ᵇ-refl (suc n) = ≡ᵇ-refl n

<ᵇ-complete : ∀ {m n} → suc m ≤ n → (m <ᵇ n) ≡ true
<ᵇ-complete {zero} (s≤s below) = refl
<ᵇ-complete {suc m} (s≤s below) = <ᵇ-complete below

<ᵇ-refuse : ∀ {m n} → n ≤ m → (m <ᵇ n) ≡ false
<ᵇ-refuse {m} z≤n = refl
<ᵇ-refuse (s≤s below) = <ᵇ-refuse below

_∨_ : Bool → Bool → Bool
true ∨ right = true
false ∨ right = right

_∧_ : Bool → Bool → Bool
true ∧ right = right
false ∧ right = false

-- The rejection test of `content_length` for budget q * 10 + r.
rejects : (q r length digit : ℕ) → Bool
rejects q r length digit = (q <ᵇ length) ∨ ((length ≡ᵇ q) ∧ (r <ᵇ digit))

-- Trichotomy as the guard reads it.
data Order (l q : ℕ) : Set where
  less : suc l ≤ q → Order l q
  equal : l ≡ q → Order l q
  greater : suc q ≤ l → Order l q

order : ∀ l q → Order l q
order zero zero = equal refl
order zero (suc q) = less (s≤s z≤n)
order (suc l) zero = greater (s≤s z≤n)
order (suc l) (suc q) with order l q
... | less below = less (s≤s below)
... | equal same = equal (cong suc same)
... | greater above = greater (s≤s above)

≤-lower : ∀ {m n} → suc m ≤ n → m ≤ n
≤-lower (s≤s below) = ≤-step below

<ᵇ-irrefl : ∀ n → (n <ᵇ n) ≡ false
<ᵇ-irrefl n = <ᵇ-refuse (≤-refl n)

≡ᵇ-less : ∀ {m n} → suc m ≤ n → (m ≡ᵇ n) ≡ false
≡ᵇ-less {zero} (s≤s below) = refl
≡ᵇ-less {suc m} (s≤s below) = ≡ᵇ-less below

+-cancel-≤ : ∀ k {m n} → k + m ≤ k + n → m ≤ n
+-cancel-≤ zero below = below
+-cancel-≤ (suc k) (s≤s below) = +-cancel-≤ k below

-- The step value exceeds the budget q * 10 + r.
Exceeds : (q r length digit : ℕ) → Set
Exceeds q r length digit = suc (q * 10 + r) ≤ length * 10 + digit

-- A step the guard rejects exceeds the budget.
rejects-sound : ∀ q r l d → suc r ≤ 10 → rejects q r l d ≡ true →
  Exceeds q r l d
rejects-sound q r l d low refusal with order l q
... | greater above =
  ≤-trans (digit-below (q * 10) r low)
    (≤-trans (*-mono 10 above) (≤-+ʳ (l * 10) d))
rejects-sound q r l d low refusal | equal refl
  rewrite <ᵇ-irrefl l | ≡ᵇ-refl l =
  ≤-trans (≡-≤ (sym (+-suc (l * 10) r)))
    (+-monoʳ (l * 10) (<ᵇ-sound r d refusal))
rejects-sound q r l d low refusal | less below
  rewrite <ᵇ-refuse {q} {l} (≤-lower below) | ≡ᵇ-less below with refusal
... | ()

-- Every step that exceeds the budget is rejected.
rejects-complete : ∀ q r l d → suc d ≤ 10 → Exceeds q r l d →
  rejects q r l d ≡ true
rejects-complete q r l d low exceeds with order l q
... | greater above rewrite <ᵇ-complete above = refl
rejects-complete q r l d low exceeds | equal refl
  rewrite <ᵇ-irrefl l | ≡ᵇ-refl l =
  <ᵇ-complete (+-cancel-≤ (l * 10)
    (≤-trans (≡-≤ (+-suc (l * 10) r)) exceeds))
rejects-complete q r l d low exceeds | less below
  with () ← ≤-irrefl (≤-lower
    (≤-trans (s≤s (≤-trans (digit-below (l * 10) d low)
      (≤-trans (*-mono 10 below) (≤-+ʳ (q * 10) r)))) exceeds))

true≢false : true ≡ false → ⊥
true≢false ()

-- An accepted step stays within the budget.
accepts-within : ∀ q r l d → suc d ≤ 10 → rejects q r l d ≡ false →
  l * 10 + d ≤ q * 10 + r
accepts-within q r l d low accepted
  with (q * 10 + r) <ᵇ (l * 10 + d) in comparison
... | false = <ᵇ-false (q * 10 + r) (l * 10 + d) comparison
... | true
  with () ← true≢false
    (trans (sym (rejects-complete q r l d low
      (<ᵇ-sound (q * 10 + r) (l * 10 + d) comparison))) accepted)

-- The whole value: `length` folds the digits from left to right.
data Digits : List ℕ → Set where
  [] : Digits []
  _∷_ : ∀ {d ds} → suc d ≤ 10 → Digits ds → Digits (d ∷ ds)

decimal : ℕ → List ℕ → ℕ
decimal value [] = value
decimal value (d ∷ ds) = decimal (value * 10 + d) ds

read-digits : (q r value : ℕ) → List ℕ → Maybe ℕ
read-digits q r value [] = just value
read-digits q r value (d ∷ ds) with rejects q r value d
... | true = nothing
... | false = read-digits q r (value * 10 + d) ds

-- A value only grows as digits are appended.
times-ten : ∀ value → value ≤ value * 10
times-ten zero = z≤n
times-ten (suc value) =
  s≤s (≤-trans (times-ten value)
    (≤-trans (≤-+ʳ (value * 10) 9) (≡-≤ (+-comm (value * 10) 9))))

decimal-grows : ∀ value ds → value ≤ decimal value ds
decimal-grows value [] = ≤-refl value
decimal-grows value (d ∷ ds) =
  ≤-trans (≤-trans (times-ten value) (≤-+ʳ (value * 10) d))
    (decimal-grows (value * 10 + d) ds)

-- A read value is the decimal value of the digits and within the budget.
read-sound : ∀ q r value ds → Digits ds → value ≤ q * 10 + r →
  ∀ {result} → read-digits q r value ds ≡ just result →
  (result ≡ decimal value ds) × (result ≤ q * 10 + r)
read-sound q r value [] [] within refl = refl , within
read-sound q r value (d ∷ ds) (low ∷ digits) within read
  with rejects q r value d in guard
... | true with read
...   | ()
read-sound q r value (d ∷ ds) (low ∷ digits) within read | false =
  read-sound q r (value * 10 + d) ds digits
    (accepts-within q r value d low guard) read

-- Every value within the budget is read in full.
read-complete : ∀ q r value ds → suc r ≤ 10 → Digits ds →
  decimal value ds ≤ q * 10 + r →
  read-digits q r value ds ≡ just (decimal value ds)
read-complete q r value [] low [] within = refl
read-complete q r value (d ∷ ds) low (low′ ∷ digits) within
  with rejects q r value d in guard
... | false = read-complete q r (value * 10 + d) ds low digits within
... | true
  with () ← ≤-irrefl (≤-trans (rejects-sound q r value d low guard)
    (≤-trans (decimal-grows (value * 10 + d) ds) within))

_ : read-digits 1 6 0 (1 ∷ 6 ∷ []) ≡ just 16
_ = refl

_ : read-digits 1 6 0 (1 ∷ 7 ∷ []) ≡ nothing
_ = refl

_ : read-digits 1 6 0 (0 ∷ 0 ∷ 1 ∷ 6 ∷ []) ≡ just 16
_ = refl
