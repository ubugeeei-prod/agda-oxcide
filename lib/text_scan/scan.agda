{-# OPTIONS --safe --without-K #-}

module scan where

open import Agda.Builtin.Nat using (zero; suc; _+_; _==_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- A search returns the position of the first occurrence of a byte, or the
-- length of the text when there is none. Bytes are numbers here.

infixr 5 _++_

_++_ : List ℕ → List ℕ → List ℕ
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

length : List ℕ → ℕ
length [] = 0
length (b ∷ bs) = suc (length bs)

-- Is the needle among the bytes?
infix 4 _∈ᵇ_

_∈ᵇ_ : ℕ → List ℕ → Bool
n ∈ᵇ [] = false
n ∈ᵇ (b ∷ bs) with b == n
... | true = true
... | false = n ∈ᵇ bs

-- The scalar search: one byte at a time.
find : ℕ → List ℕ → ℕ
find n [] = 0
find n (b ∷ bs) with b == n
... | true = 0
... | false = suc (find n bs)

------------------------------------------------------------------------
-- What the scalar search returns

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

infix 4 _≤_

data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

-- The result never leaves the text.
find-≤ : ∀ n bs → find n bs ≤ length bs
find-≤ n [] = z≤n
find-≤ n (b ∷ bs) with b == n
... | true = z≤n
... | false = s≤s (find-≤ n bs)

-- Bytes without the needle are passed over …
find-skip : ∀ n pre rest → (n ∈ᵇ pre) ≡ false →
  find n (pre ++ rest) ≡ length pre + find n rest
find-skip n [] rest absent = refl
find-skip n (b ∷ pre) rest absent with b == n
find-skip n (b ∷ pre) rest () | true
... | false rewrite find-skip n pre rest absent = refl

-- … so a text without it is searched to its end …
+-identityʳ : ∀ n → n + 0 ≡ n
+-identityʳ zero = refl
+-identityʳ (suc n) rewrite +-identityʳ n = refl

++-identityʳ : ∀ bs → bs ++ [] ≡ bs
++-identityʳ [] = refl
++-identityʳ (b ∷ bs) rewrite ++-identityʳ bs = refl

find-miss : ∀ n bs → (n ∈ᵇ bs) ≡ false → find n bs ≡ length bs
find-miss n bs absent with find-skip n bs [] absent
... | skipped rewrite ++-identityʳ bs | +-identityʳ (length bs) = skipped

-- … and the first occurrence is reported exactly, whatever follows it.
find-first : ∀ n pre post → (n ∈ᵇ pre) ≡ false →
  find n (pre ++ n ∷ post) ≡ length pre
find-first n pre post absent
  rewrite find-skip n pre (n ∷ post) absent | ==-refl n = +-identityʳ (length pre)

------------------------------------------------------------------------
-- Searching a block at a time

concat : List (List ℕ) → List ℕ
concat [] = []
concat (block ∷ blocks) = block ++ concat blocks

-- A block test answers for a whole block at once. It may report a candidate
-- where there is none, but when it reports none the needle is not there.
-- Eight byte lanes in a machine word, or sixteen in a vector register, are
-- such tests; nothing below depends on the size of a block.
Sound : (ℕ → List ℕ → Bool) → Set
Sound test = ∀ n block → test n block ≡ false → (n ∈ᵇ block) ≡ false

-- Skip the blocks the test clears; finish with the scalar search from the
-- first block it does not clear, or in the tail that is shorter than a block.
blockwise : (ℕ → List ℕ → Bool) → ℕ → List (List ℕ) → List ℕ → ℕ
blockwise test n [] tail = find n tail
blockwise test n (block ∷ blocks) tail with test n block
... | false = length block + blockwise test n blocks tail
... | true = find n (block ++ (concat blocks ++ tail))

++-assoc : ∀ xs ys zs → (xs ++ ys) ++ zs ≡ xs ++ (ys ++ zs)
++-assoc [] ys zs = refl
++-assoc (x ∷ xs) ys zs rewrite ++-assoc xs ys zs = refl

-- The blockwise search returns what the scalar search returns, for every
-- sound test and every way of cutting the text into blocks. A false
-- candidate costs time, never correctness.
blockwise-find : ∀ test → Sound test → ∀ n blocks tail →
  blockwise test n blocks tail ≡ find n (concat blocks ++ tail)
blockwise-find test sound n [] tail = refl
blockwise-find test sound n (block ∷ blocks) tail
  rewrite ++-assoc block (concat blocks) tail
  with test n block in cleared
... | true = refl
... | false
  rewrite find-skip n block (concat blocks ++ tail) (sound n block cleared)
        | blockwise-find test sound n blocks tail = refl

-- The test that always reports a candidate is sound, and with it the
-- blockwise search is the scalar one.
always : ℕ → List ℕ → Bool
always n block = true

always-sound : Sound always
always-sound n block ()

-- That the zero-lane mask of the word search is a sound test for machine
-- integers is not proved here; the executable cases compare it with the
-- scalar search over every byte value, lane, and range.

-- A printable run is a prefix whose bytes all pass the ASCII and delimiter
-- predicate. Use the same model for any choice of delimiters.
prefix : (ℕ → Bool) → List ℕ → ℕ
prefix plain [] = 0
prefix plain (byte ∷ rest) with plain byte
... | false = 0
... | true = suc (prefix plain rest)

prefix-bounded : ∀ plain bytes → prefix plain bytes ≤ length bytes
prefix-bounded plain [] = z≤n
prefix-bounded plain (byte ∷ rest) with plain byte
... | false = z≤n
... | true = s≤s (prefix-bounded plain rest)

prefix-stops : ∀ plain byte rest → plain byte ≡ false → prefix plain (byte ∷ rest) ≡ 0
prefix-stops plain byte rest rejected rewrite rejected = refl

all-plain : (ℕ → Bool) → List ℕ → Bool
all-plain plain [] = true
all-plain plain (byte ∷ rest) with plain byte
... | false = false
... | true = all-plain plain rest

prefix-skip : ∀ plain block tail → all-plain plain block ≡ true →
  prefix plain (block ++ tail) ≡ length block + prefix plain tail
prefix-skip plain [] tail admitted = refl
prefix-skip plain (byte ∷ block) tail admitted with plain byte
... | false with admitted
...   | ()
prefix-skip plain (byte ∷ block) tail admitted | true
  rewrite prefix-skip plain block tail admitted = refl

-- A conservative word predicate may stop at a harmless candidate. Refining
-- from that byte range returns the same prefix as the scalar search.
Clear : (ℕ → Bool) → (List ℕ → Bool) → Set
Clear plain safe = ∀ block → safe block ≡ true → all-plain plain block ≡ true

prefix-blocks : (ℕ → Bool) → (List ℕ → Bool) → List (List ℕ) → List ℕ → ℕ
prefix-blocks plain safe [] tail = prefix plain tail
prefix-blocks plain safe (block ∷ blocks) tail with safe block
... | false = prefix plain (block ++ (concat blocks ++ tail))
... | true = length block + prefix-blocks plain safe blocks tail

prefix-blocks-correct : ∀ plain safe → Clear plain safe → ∀ blocks tail →
  prefix-blocks plain safe blocks tail ≡ prefix plain (concat blocks ++ tail)
prefix-blocks-correct plain safe clear [] tail = refl
prefix-blocks-correct plain safe clear (block ∷ blocks) tail
  rewrite ++-assoc block (concat blocks) tail
  with safe block in admitted
... | false = refl
... | true
  rewrite prefix-skip plain block (concat blocks ++ tail) (clear block admitted)
        | prefix-blocks-correct plain safe clear blocks tail = refl

-- The DEL mask tests the original high bit together with the high bit after
-- adding one. Model a lane's low bits in carry order, least significant first.
carry-into-high : List Bool → Bool
carry-into-high [] = true
carry-into-high (false ∷ _) = false
carry-into-high (true ∷ low) = carry-into-high low

high-after-increment : Bool → List Bool → Bool
high-after-increment false low = carry-into-high low
high-after-increment true low with carry-into-high low
... | false = true
... | true = false

carry-out : Bool → List Bool → Bool
carry-out false low = false
carry-out true low = carry-into-high low

marked-high : Bool → List Bool → Bool
marked-high false low = high-after-increment false low
marked-high true low = true

-- For seven low bits, carry into the high bit singles out DEL. At the first
-- marked lane, no preceding ASCII lane can have supplied an outgoing carry.
mark-ascii : ∀ low → marked-high false low ≡ carry-into-high low
mark-ascii low = refl

mark-non-ascii : ∀ low → marked-high true low ≡ true
mark-non-ascii low = refl

ascii-stops-carry : ∀ low → carry-out false low ≡ false
ascii-stops-carry low = refl
