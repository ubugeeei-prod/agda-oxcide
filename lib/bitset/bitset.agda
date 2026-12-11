{-# OPTIONS --safe --without-K #-}

module bitset where

open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Nat using (Nat; zero; suc; _+_)

private
  variable
    n : Nat

-- The capacity determines the available positions. The model represents each
-- logical lane directly. The word layout of large sets is modelled at the
-- end; native tests exercise the word masks and byte offsets.
data Index : Nat → Set where
  first : Index (suc n)
  next : Index n → Index (suc n)

data Bits : Nat → Set where
  empty : Bits zero
  _∷_ : Bool → Bits n → Bits (suc n)

contains : Index n → Bits n → Bool
contains first (b ∷ _) = b
contains (next i) (_ ∷ bs) = contains i bs

write : Index n → Bool → Bits n → Bits n
write first v (_ ∷ bs) = v ∷ bs
write (next i) v (b ∷ bs) = b ∷ write i v bs

insert : Index n → Bits n → Bits n
insert i = write i true

record Removal (size : Nat) : Set where
  constructor removed
  field
    wasPresent : Bool
    remaining : Bits size

remove : Index n → Bits n → Removal n
remove i bs = removed (contains i bs) (write i false bs)

clear : ∀ n → Bits n
clear zero = empty
clear (suc n) = false ∷ clear n

isEmpty : Bits n → Bool
isEmpty empty = true
isEmpty (true ∷ _) = false
isEmpty (false ∷ bs) = isEmpty bs

checkedIndex : ∀ n → Nat → Maybe (Index n)
checkedIndex zero _ = nothing
checkedIndex (suc n) zero = just first
checkedIndex (suc n) (suc k) with checkedIndex n k
... | nothing = nothing
... | just i = just (next i)

outside-capacity : ∀ n extra → checkedIndex n (n + extra) ≡ nothing
outside-capacity zero _ = refl
outside-capacity (suc n) extra rewrite outside-capacity n extra = refl

write-at-index : ∀ (i : Index n) v bs → contains i (write i v bs) ≡ v
write-at-index first v (b ∷ bs) = refl
write-at-index (next i) v (b ∷ bs) = write-at-index i v bs

-- A write leaves the membership of every distinct index intact.
data Distinct : {size : Nat} → Index size → Index size → Set where
  before : ∀ {j : Index n} → Distinct first (next j)
  after : ∀ {i : Index n} → Distinct (next i) first
  deeper : ∀ {i j : Index n} → Distinct i j → Distinct (next i) (next j)

write-at-other : ∀ {i j : Index n} → Distinct i j → ∀ v bs →
  contains j (write i v bs) ≡ contains j bs
write-at-other before v (b ∷ bs) = refl
write-at-other after v (b ∷ bs) = refl
write-at-other (deeper d) v (b ∷ bs) = write-at-other d v bs

insert-present : ∀ (i : Index n) bs → contains i (insert i bs) ≡ true
insert-present i bs = write-at-index i true bs

remove-absent : ∀ (i : Index n) bs →
  contains i (Removal.remaining (remove i bs)) ≡ false
remove-absent i bs = write-at-index i false bs

remove-reports-previous : ∀ (i : Index n) bs →
  Removal.wasPresent (remove i bs) ≡ contains i bs
remove-reports-previous i bs = refl

clear-absent : ∀ (i : Index n) → contains i (clear n) ≡ false
clear-absent first = refl
clear-absent (next i) = clear-absent i

clear-empty : ∀ n → isEmpty (clear n) ≡ true
clear-empty zero = refl
clear-empty (suc n) = clear-empty n

empty-absent : ∀ (i : Index n) bs → isEmpty bs ≡ true → contains i bs ≡ false
empty-absent first (true ∷ _) ()
empty-absent first (false ∷ _) p = refl
empty-absent (next i) (true ∷ _) ()
empty-absent (next i) (false ∷ bs) p = empty-absent i bs p

------------------------------------------------------------------------
-- Word layout of large sets

-- A set above 64 bits stores ((capacity - 1) lsr 6) + 1 native words and
-- reads lane `index` with an unchecked 8-byte load at (index lsr 6) lsl 3
-- under the mask 1 lsl (index land 63). The model writes an index as
-- bit + word * 64 with bit < 64, which is what `lsr 6` and `land 63`
-- compute for a nonnegative index, and proves that every index below the
-- capacity loads a word inside the buffer and that distinct indices use
-- distinct (word, bit) lanes. It does not model the 64-bit operations.

open import Agda.Builtin.Nat using (_*_)

infix 4 _≤_ _<_
data _≤_ : Nat → Nat → Set where
  z≤n : ∀ {m} → zero ≤ m
  s≤s : ∀ {l m} → l ≤ m → suc l ≤ suc m

_<_ : Nat → Nat → Set
l < m = suc l ≤ m

data ⊥ : Set where

data _×_ (A B : Set) : Set where
  _,_ : A → B → A × B

cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
cong f refl = refl

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl equal = equal

≤-refl : ∀ m → m ≤ m
≤-refl zero = z≤n
≤-refl (suc m) = s≤s (≤-refl m)

≤-trans : ∀ {l m o} → l ≤ m → m ≤ o → l ≤ o
≤-trans z≤n below = z≤n
≤-trans (s≤s below) (s≤s above) = s≤s (≤-trans below above)

≡-≤ : ∀ {l m} → l ≡ m → l ≤ m
≡-≤ {l} refl = ≤-refl l

+-zero : ∀ m → m + zero ≡ m
+-zero zero = refl
+-zero (suc m) = cong suc (+-zero m)

+-suc : ∀ l m → l + suc m ≡ suc (l + m)
+-suc zero m = refl
+-suc (suc l) m = cong suc (+-suc l m)

+-comm : ∀ l m → l + m ≡ m + l
+-comm zero m = sym (+-zero m)
+-comm (suc l) m = trans (cong suc (+-comm l m)) (sym (+-suc m l))

+-cancel : ∀ k {a b} → k + a ≡ k + b → a ≡ b
+-cancel zero equal = equal
+-cancel (suc k) equal = +-cancel k (suc-injective equal)
  where
  suc-injective : ∀ {l m} → suc l ≡ suc m → l ≡ m
  suc-injective refl = refl

+-monoʳ : ∀ k {l m} → l ≤ m → k + l ≤ k + m
+-monoʳ zero below = below
+-monoʳ (suc k) below = s≤s (+-monoʳ k below)

≤-+ʳ : ∀ l m → l ≤ l + m
≤-+ʳ zero m = z≤n
≤-+ʳ (suc l) m = s≤s (≤-+ʳ l m)

≤-cancel : ∀ k {a b} → k + a ≤ k + b → a ≤ b
≤-cancel zero below = below
≤-cancel (suc k) (s≤s below) = ≤-cancel k below

interchange : ∀ d k m → d + (k + m) ≡ k + (d + m)
interchange zero k m = refl
interchange (suc d) k m =
  trans (cong suc (interchange d k m)) (sym (+-suc k (d + m)))

-- A low digit below the base never reaches the base.
below-base : ∀ {a k} m → a < k → k + m ≤ a → ⊥
below-base {suc a} {suc k} m (s≤s below) (s≤s above) = below-base m below above

-- An index below the capacity lies in a word below the word count.
word-bounded : ∀ k {bit bit′} word word′ → bit < k → bit′ < k →
  bit + word * k ≤ bit′ + word′ * k → word ≤ word′
word-bounded k zero word′ low low′ below = z≤n
word-bounded k {bit} {bit′} (suc word) zero low low′ below with
  below-base (bit + word * k) low′
    (≤-trans (≡-≤ (sym (interchange bit k (word * k))))
      (≤-trans below (≡-≤ (+-zero bit′))))
... | ()
word-bounded k {bit} {bit′} (suc word) (suc word′) low low′ below =
  s≤s (word-bounded k word word′ low low′
    (≤-cancel k (≤-trans (≡-≤ (sym (interchange bit k (word * k))))
      (≤-trans below (≡-≤ (interchange bit′ k (word′ * k)))))))

-- The load at byte offset word * 8 reads eight bytes inside a buffer of
-- (last-word + 1) * 8 bytes, where capacity - 1 = last-bit + last-word * 64.
load-inside : ∀ {bit last-bit} word last-word → bit < 64 → last-bit < 64 →
  bit + word * 64 ≤ last-bit + last-word * 64 →
  word * 8 + 8 ≤ suc last-word * 8
load-inside word last-word low last-low below =
  ≤-trans (≡-≤ (+-comm (word * 8) 8))
    (+-monoʳ 8 (times-eight (word-bounded 64 word last-word low last-low below)))
  where
  times-eight : ∀ {l m} → l ≤ m → l * 8 ≤ m * 8
  times-eight z≤n = z≤n
  times-eight (s≤s below) = +-monoʳ 8 (times-eight below)

-- Distinct (word, bit) lanes for distinct indices: the decomposition is
-- unique, so an update through one lane never changes another index.
lanes-unique : ∀ k {bit bit′} word word′ → bit < k → bit′ < k →
  bit + word * k ≡ bit′ + word′ * k → (bit ≡ bit′) × (word ≡ word′)
lanes-unique k {bit} {bit′} zero zero low low′ equal =
  trans (sym (+-zero bit)) (trans equal (+-zero bit′)) , refl
lanes-unique k {bit} {bit′} zero (suc word′) low low′ equal with
  below-base (bit′ + word′ * k) low
    (≡-≤ (sym (trans (sym (+-zero bit)) (trans equal (interchange bit′ k (word′ * k))))))
... | ()
lanes-unique k {bit} {bit′} (suc word) zero low low′ equal with
  below-base (bit + word * k) low′
    (≡-≤ (sym (trans (sym (+-zero bit′))
      (trans (sym equal) (interchange bit k (word * k))))))
... | ()
lanes-unique k {bit} {bit′} (suc word) (suc word′) low low′ equal
  with lanes-unique k word word′ low low′
    (+-cancel k (trans (sym (interchange bit k (word * k)))
      (trans equal (interchange bit′ k (word′ * k)))))
... | same-bit , same-word = same-bit , cong suc same-word
