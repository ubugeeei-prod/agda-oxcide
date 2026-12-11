{-# OPTIONS --safe --without-K #-}

module hash where

open import Agda.Builtin.Nat using (Nat; zero; suc; _+_)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- The native mix consumes words from left to right. The model records each
-- input to the mixer and abstracts away the finite-width arithmetic.
data State : Set where
  start : Nat → State
  mixed : State → Nat → State

feed : State → List Nat → State
feed state [] = state
feed state (word ∷ rest) = feed (mixed state word) rest

_++_ : List Nat → List Nat → List Nat
[] ++ right = right
(head ∷ left) ++ right = head ∷ (left ++ right)

feed-append : (state : State) (prefix suffix : List Nat) →
  feed state (prefix ++ suffix) ≡ feed (feed state prefix) suffix
feed-append state [] suffix = refl
feed-append state (word ∷ prefix) suffix = feed-append (mixed state word) prefix suffix

data ⊥ : Set where

order : (state : State) → mixed (mixed state 0) 1 ≡ mixed (mixed state 1) 0 → ⊥
order state ()

infix 4 _≤_

data _≤_ : Nat → Nat → Set where
  below : ∀ {n} → zero ≤ n
  next : ∀ {m n} → m ≤ n → suc m ≤ suc n

prefix-fits : (prefix tail : Nat) → prefix ≤ prefix + tail
prefix-fits zero tail = below
prefix-fits (suc prefix) tail = next (prefix-fits prefix tail)

-- Eight bytes remain readable when a word and its tail fit the slice.
word-fits : (tail : Nat) → 8 ≤ 8 + tail
word-fits tail = prefix-fits 8 tail

------------------------------------------------------------------------
-- Lossless word stream

-- `slice` mixes the length first. While at least eight bytes remain it
-- consumes seven of them as one little-endian 56-bit word; the remaining one
-- to seven bytes form one tail word. The model below proves that this word
-- stream determines the bytes, so every collision of `slice` on equal seeds
-- comes from the finite-width mixer, which this file does not model.

open import Agda.Builtin.Nat using (_*_)

Bytes : Set
Bytes = List Nat

cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
cong f refl = refl

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl equality = equality

cons-equal : ∀ {A : Set} {head head′ : A} {tail tail′ : List A} →
  head ≡ head′ → tail ≡ tail′ → head ∷ tail ≡ head′ ∷ tail′
cons-equal refl refl = refl

suc-injective : ∀ {m n} → suc m ≡ suc n → m ≡ n
suc-injective refl = refl

head-equal : ∀ {A : Set} {head head′ : A} {tail tail′} →
  head ∷ tail ≡ head′ ∷ tail′ → head ≡ head′
head-equal refl = refl

tail-equal : ∀ {A : Set} {head head′ : A} {tail tail′} →
  head ∷ tail ≡ head′ ∷ tail′ → tail ≡ tail′
tail-equal refl = refl

infix 4 _<_
_<_ : Nat → Nat → Set
m < n = suc m ≤ n

data _×_ (A B : Set) : Set where
  _,_ : A → B → A × B

+-zero : ∀ m → m + zero ≡ m
+-zero zero = refl
+-zero (suc m) = cong suc (+-zero m)

+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n = cong suc (+-suc m n)

+-cancel : ∀ k {a b} → k + a ≡ k + b → a ≡ b
+-cancel zero equality = equality
+-cancel (suc k) equality = +-cancel k (suc-injective equality)

interchange : ∀ d k m → d + (k + m) ≡ k + (d + m)
interchange zero k m = refl
interchange (suc d) k m =
  trans (cong suc (interchange d k m)) (sym (+-suc k (d + m)))

below-base : ∀ {a k} m → a < k → a ≡ k + m → ⊥
below-base {k = suc k} m (next fits) refl = escape m fits
  where
  escape : ∀ {k} m → suc (k + m) ≤ k → ⊥
  escape {suc k} m (next fits) = escape m fits

-- Unique base-k decomposition with a low digit below k.
digits : ∀ k {d d′} x y → d < k → d′ < k →
  d + x * k ≡ d′ + y * k → (d ≡ d′) × (x ≡ y)
digits k {d} {d′} zero zero low low′ equality =
  trans (sym (+-zero d)) (trans equality (+-zero d′)) , refl
digits k {d} {d′} zero (suc y) low low′ equality
  with below-base (d′ + y * k) low
         (trans (sym (+-zero d)) (trans equality (interchange d′ k (y * k))))
... | ()
digits k {d} {d′} (suc x) zero low low′ equality
  with below-base (d + x * k) low′
         (trans (sym (+-zero d′))
           (trans (sym equality) (interchange d k (x * k))))
... | ()
digits k {d} {d′} (suc x) (suc y) low low′ equality
  with digits k x y low low′
         (+-cancel k (trans (sym (interchange d k (x * k)))
           (trans equality (interchange d′ k (y * k)))))
... | same-digit , same-high = same-digit , cong suc same-high

length : ∀ {A : Set} → List A → Nat
length [] = zero
length (head ∷ tail) = suc (length tail)

map : ∀ {A B : Set} → (A → B) → List A → List B
map f [] = []
map f (head ∷ tail) = f head ∷ map f tail

concat : List Bytes → Bytes
concat [] = []
concat (chunk ∷ chunks) = chunk ++ concat chunks

-- Little-endian bytes: the value of a 56-bit load or of the packed tail.
payload : Bytes → Nat
payload [] = zero
payload (head ∷ tail) = head + payload tail * 256

data Octets : Bytes → Set where
  [] : Octets []
  _∷_ : ∀ {head tail} → head < 256 → Octets tail → Octets (head ∷ tail)

payload-injective : ∀ {left right} → Octets left → Octets right →
  length left ≡ length right → payload left ≡ payload right → left ≡ right
payload-injective [] [] lengths payloads = refl
payload-injective [] (octet ∷ octets) () payloads
payload-injective (octet ∷ octets) [] () payloads
payload-injective {head ∷ tail} {head′ ∷ tail′}
  (low ∷ octets) (low′ ∷ octets′) lengths payloads
  with digits 256 (payload tail) (payload tail′) low low′ payloads
... | same-head , same-tail =
  cons-equal same-head
    (payload-injective octets octets′ (suc-injective lengths) same-tail)

-- The loop takes seven bytes while eight remain, then one nonempty tail.
chunks : Bytes → List Bytes
chunks (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ b₅ ∷ b₆ ∷ b₇ ∷ rest) =
  (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ b₅ ∷ b₆ ∷ []) ∷ chunks (b₇ ∷ rest)
chunks [] = []
chunks (b₀ ∷ []) = (b₀ ∷ []) ∷ []
chunks (b₀ ∷ b₁ ∷ []) = (b₀ ∷ b₁ ∷ []) ∷ []
chunks (b₀ ∷ b₁ ∷ b₂ ∷ []) = (b₀ ∷ b₁ ∷ b₂ ∷ []) ∷ []
chunks (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ []) = (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ []) ∷ []
chunks (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ []) = (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ []) ∷ []
chunks (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ b₅ ∷ []) =
  (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ b₅ ∷ []) ∷ []
chunks (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ b₅ ∷ b₆ ∷ []) =
  (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ b₅ ∷ b₆ ∷ []) ∷ []

-- The mixer inputs after the seed: the length, then every word.
inputs : Bytes → List Nat
inputs bytes = length bytes ∷ map payload (chunks bytes)

-- Chunk lengths depend only on the slice length.
shape : Nat → List Nat
shape (suc (suc (suc (suc (suc (suc (suc (suc n)))))))) = 7 ∷ shape (suc n)
shape zero = []
shape (suc n) = suc n ∷ []

chunks-shape : ∀ bytes → map length (chunks bytes) ≡ shape (length bytes)
chunks-shape (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ b₅ ∷ b₆ ∷ b₇ ∷ rest) =
  cong (7 ∷_) (chunks-shape (b₇ ∷ rest))
chunks-shape [] = refl
chunks-shape (b₀ ∷ []) = refl
chunks-shape (b₀ ∷ b₁ ∷ []) = refl
chunks-shape (b₀ ∷ b₁ ∷ b₂ ∷ []) = refl
chunks-shape (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ []) = refl
chunks-shape (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ []) = refl
chunks-shape (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ b₅ ∷ []) = refl
chunks-shape (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ b₅ ∷ b₆ ∷ []) = refl

-- Every chunk holds between one and seven bytes.
data Chunk : Bytes → Set where
  chunk : ∀ {bytes} → 0 < length bytes → length bytes < 8 → Chunk bytes

data All {A : Set} (P : A → Set) : List A → Set where
  [] : All P []
  _∷_ : ∀ {head tail} → P head → All P tail → All P (head ∷ tail)

chunks-bounded : ∀ bytes → All Chunk (chunks bytes)
chunks-bounded (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ b₅ ∷ b₆ ∷ b₇ ∷ rest) =
  chunk (next below) (bounded 8) ∷ chunks-bounded (b₇ ∷ rest)
  where
  bounded : ∀ n → n ≤ n
  bounded zero = below
  bounded (suc n) = next (bounded n)
chunks-bounded [] = []
chunks-bounded (b₀ ∷ []) = chunk (next below) (next (next below)) ∷ []
chunks-bounded (b₀ ∷ b₁ ∷ []) =
  chunk (next below) (next (next (next below))) ∷ []
chunks-bounded (b₀ ∷ b₁ ∷ b₂ ∷ []) =
  chunk (next below) (next (next (next (next below)))) ∷ []
chunks-bounded (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ []) =
  chunk (next below) (next (next (next (next (next below))))) ∷ []
chunks-bounded (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ []) =
  chunk (next below) (next (next (next (next (next (next below)))))) ∷ []
chunks-bounded (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ b₅ ∷ []) =
  chunk (next below)
    (next (next (next (next (next (next (next below))))))) ∷ []
chunks-bounded (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ b₅ ∷ b₆ ∷ []) =
  chunk (next below)
    (next (next (next (next (next (next (next (next below)))))))) ∷ []

-- Concatenating the chunks gives back the slice.
chunks-lossless : ∀ bytes → concat (chunks bytes) ≡ bytes
chunks-lossless (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ b₅ ∷ b₆ ∷ b₇ ∷ rest) =
  cong (λ tail → b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ b₅ ∷ b₆ ∷ tail)
    (chunks-lossless (b₇ ∷ rest))
chunks-lossless [] = refl
chunks-lossless (b₀ ∷ []) = refl
chunks-lossless (b₀ ∷ b₁ ∷ []) = refl
chunks-lossless (b₀ ∷ b₁ ∷ b₂ ∷ []) = refl
chunks-lossless (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ []) = refl
chunks-lossless (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ []) = refl
chunks-lossless (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ b₅ ∷ []) = refl
chunks-lossless (b₀ ∷ b₁ ∷ b₂ ∷ b₃ ∷ b₄ ∷ b₅ ∷ b₆ ∷ []) = refl

chunks-octets : ∀ {bytes} → Octets bytes → All Octets (chunks bytes)
chunks-octets (o₀ ∷ o₁ ∷ o₂ ∷ o₃ ∷ o₄ ∷ o₅ ∷ o₆ ∷ o₇ ∷ rest) =
  (o₀ ∷ o₁ ∷ o₂ ∷ o₃ ∷ o₄ ∷ o₅ ∷ o₆ ∷ []) ∷ chunks-octets (o₇ ∷ rest)
chunks-octets [] = []
chunks-octets (o₀ ∷ []) = (o₀ ∷ []) ∷ []
chunks-octets (o₀ ∷ o₁ ∷ []) = (o₀ ∷ o₁ ∷ []) ∷ []
chunks-octets (o₀ ∷ o₁ ∷ o₂ ∷ []) = (o₀ ∷ o₁ ∷ o₂ ∷ []) ∷ []
chunks-octets (o₀ ∷ o₁ ∷ o₂ ∷ o₃ ∷ []) = (o₀ ∷ o₁ ∷ o₂ ∷ o₃ ∷ []) ∷ []
chunks-octets (o₀ ∷ o₁ ∷ o₂ ∷ o₃ ∷ o₄ ∷ []) =
  (o₀ ∷ o₁ ∷ o₂ ∷ o₃ ∷ o₄ ∷ []) ∷ []
chunks-octets (o₀ ∷ o₁ ∷ o₂ ∷ o₃ ∷ o₄ ∷ o₅ ∷ []) =
  (o₀ ∷ o₁ ∷ o₂ ∷ o₃ ∷ o₄ ∷ o₅ ∷ []) ∷ []
chunks-octets (o₀ ∷ o₁ ∷ o₂ ∷ o₃ ∷ o₄ ∷ o₅ ∷ o₆ ∷ []) =
  (o₀ ∷ o₁ ∷ o₂ ∷ o₃ ∷ o₄ ∷ o₅ ∷ o₆ ∷ []) ∷ []

-- Equal words of equal-length byte chunks are equal chunks.
words-injective : ∀ {left right} → All Octets left → All Octets right →
  map length left ≡ map length right →
  map payload left ≡ map payload right → left ≡ right
words-injective [] [] lengths words = refl
words-injective [] (octets ∷ rest) () words
words-injective (octets ∷ rest) [] () words
words-injective (octets ∷ rest) (octets′ ∷ rest′) lengths words =
  cons-equal
    (payload-injective octets octets′ (head-equal lengths) (head-equal words))
    (words-injective rest rest′ (tail-equal lengths) (tail-equal words))

-- Equal mixer inputs come from equal slices.
inputs-injective : ∀ {left right} → Octets left → Octets right →
  inputs left ≡ inputs right → left ≡ right
inputs-injective {left} {right} octets octets′ same =
  trans (sym (chunks-lossless left))
    (trans (cong concat same-chunks) (chunks-lossless right))
  where
  same-length : length left ≡ length right
  same-length = head-equal same

  same-shape : map length (chunks left) ≡ map length (chunks right)
  same-shape = trans (chunks-shape left)
    (trans (cong shape same-length) (sym (chunks-shape right)))

  same-chunks : chunks left ≡ chunks right
  same-chunks = words-injective (chunks-octets octets) (chunks-octets octets′)
    same-shape (tail-equal same)
