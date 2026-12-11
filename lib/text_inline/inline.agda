{-# OPTIONS --safe --without-K #-}

module inline where

open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Nat using (Nat; zero; suc)

Bytes : Set
Bytes = List Nat

data Inline : Nat → Set where
  end : ∀ {capacity} → Inline capacity
  byte : ∀ {capacity} → Nat → Inline capacity → Inline (suc capacity)

unpack : ∀ {capacity} → Inline capacity → Bytes
unpack end = []
unpack (byte head tail) = head ∷ unpack tail

prepend : ∀ head {left right : Bytes} →
  left ≡ right → (head ∷ left) ≡ (head ∷ right)
prepend head refl = refl

data Storage (capacity : Nat) : Bytes → Set where
  packed : ∀ {bytes} (value : Inline capacity) →
    unpack value ≡ bytes → Storage capacity bytes
  shared : (bytes : Bytes) → Storage capacity bytes

own : (capacity : Nat) (bytes : Bytes) → Storage capacity bytes
own capacity [] = packed end refl
own zero (head ∷ tail) = shared (head ∷ tail)
own (suc capacity) (head ∷ tail) with own capacity tail
... | packed value agrees = packed (byte head value) (prepend head agrees)
... | shared bytes = shared (head ∷ bytes)

read : ∀ {capacity bytes} → Storage capacity bytes → Bytes
read (packed value agrees) = unpack value
read (shared bytes) = bytes

preserves-bytes : ∀ {capacity bytes} (stored : Storage capacity bytes) →
  read stored ≡ bytes
preserves-bytes (packed value agrees) = agrees
preserves-bytes (shared bytes) = refl

-- The bounded spine models the capacity and exact byte sequence. Native
-- tests exercise the word layout, borrowed ranges, and spill identity.

------------------------------------------------------------------------
-- Packed word arithmetic

-- `pack` stores byte i at bit 3 + 8i and the length in the low three bits:
-- packed = (payload lsl 3) lor length, payload = Σ byte_i lsl (8 * i).
-- Because every byte is below 256 and the length is below 8, each `lor`
-- joins disjoint bit ranges and equals addition. This model states the word
-- as that sum over unbounded naturals. It does not model 63-bit native
-- integers or the bitwise operators themselves; the native tests decode
-- every byte in every inline position.

data ⊥′ : Set where

infix 4 _<_
data _<_ : Nat → Nat → Set where
  z<s : ∀ {n} → zero < suc n
  s<s : ∀ {m n} → m < n → suc m < suc n

data _×_ (A B : Set) : Set where
  _,_ : A → B → A × B

cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
cong f refl = refl

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl equality = equality

open import Agda.Builtin.Nat using (_+_; _*_)

suc-injective : ∀ {m n} → suc m ≡ suc n → m ≡ n
suc-injective refl = refl

+-zero : ∀ m → m + zero ≡ m
+-zero zero = refl
+-zero (suc m) = cong suc (+-zero m)

+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n = cong suc (+-suc m n)

+-cancel : ∀ k {a b} → k + a ≡ k + b → a ≡ b
+-cancel zero equality = equality
+-cancel (suc k) equality = +-cancel k (suc-injective equality)

-- Move a whole base past a lower digit.
interchange : ∀ d k m → d + (k + m) ≡ k + (d + m)
interchange zero k m = refl
interchange (suc d) k m =
  trans (cong suc (interchange d k m)) (sym (+-suc k (d + m)))

-- A digit below the base never equals a sum that contains the base.
below-base : ∀ {a k} m → a < k → a ≡ k + m → ⊥′
below-base m z<s ()
below-base m (s<s below) equality = below-base m below (suc-injective equality)

-- Base-k digit decomposition is unique: a word with the low digit d and the
-- high part x determines both. `land`/`lsr` read exactly these components.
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

length : Bytes → Nat
length [] = zero
length (head ∷ tail) = suc (length tail)

payload : Bytes → Nat
payload [] = zero
payload (head ∷ tail) = head + payload tail * 256

word : Bytes → Nat
word bytes = length bytes + payload bytes * 8

-- Every element is a byte.
data Octets : Bytes → Set where
  [] : Octets []
  _∷_ : ∀ {head tail} → head < 256 → Octets tail → Octets (head ∷ tail)

cons-equal : ∀ {head head′ : Nat} {tail tail′ : Bytes} →
  head ≡ head′ → tail ≡ tail′ → head ∷ tail ≡ head′ ∷ tail′
cons-equal refl refl = refl

-- Zero padding leaves the payload unchanged, so the payload alone does not
-- identify the bytes. The length field is what separates "a" from "a\0".
payload-ignores-padding : payload (0 ∷ []) ≡ payload []
payload-ignores-padding = refl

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

-- Equal inline words hold equal byte sequences, so `equal` may compare the
-- packed integers of two inline values directly.
word-injective : ∀ {left right} → Octets left → Octets right →
  length left < 8 → length right < 8 → word left ≡ word right → left ≡ right
word-injective {left} {right} octets octets′ short short′ words
  with digits 8 (payload left) (payload right) short short′ words
... | same-length , same-payload =
  payload-injective octets octets′ same-length same-payload

-- The length field is the low digit of the word.
word-length : ∀ {bytes} (short : length bytes < 8) →
  ∀ {low high} → low < 8 → word bytes ≡ low + high * 8 →
  (length bytes ≡ low) × (payload bytes ≡ high)
word-length {bytes} short {high = high} low equality =
  digits 8 (payload bytes) high short low equality

-- The first byte is the low base-256 digit of the payload and the rest is
-- the high part, so `inline_byte` reads byte i after i such steps.
byte-digit : ∀ {head tail} → Octets (head ∷ tail) →
  ∀ {low high} → low < 256 → payload (head ∷ tail) ≡ low + high * 256 →
  (head ≡ low) × (payload tail ≡ high)
byte-digit {tail = tail} (octet ∷ octets) {high = high} low equality =
  digits 256 (payload tail) high octet low equality
