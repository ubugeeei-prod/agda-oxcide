{-# OPTIONS --safe --without-K #-}

module utf8 where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- The decoder reads a leading byte and the continuation bytes it announces.
-- The model keeps of a byte only its class, not its payload bits.

data Byte : Set where
  ascii : Byte -- 0xxxxxxx, a scalar by itself
  lead : ℕ → Byte -- announces suc n continuation bytes (n is 0, 1, or 2 in UTF-8)
  cont : Byte -- 10xxxxxx, continues a scalar
  bad : Byte -- a byte no encoding contains

-- Decoding at a position gives a scalar that occupies further bytes, or
-- reports the byte as malformed (scalar -1 in the implementation).
data Decoded : Set where
  scalar : (extra : ℕ) → Decoded
  malformed : Decoded

private
  variable
    A B : Set

infixr 5 _++_

_++_ : List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

length : List A → ℕ
length [] = zero
length (_ ∷ xs) = suc (length xs)

replicate : ℕ → A → List A
replicate zero x = []
replicate (suc n) x = x ∷ replicate n x

map : (A → B) → List A → List B
map f [] = []
map f (x ∷ xs) = f x ∷ map f xs

infix 4 _≤_

data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

------------------------------------------------------------------------
-- Decoding one scalar

-- Does the input start with n continuation bytes? The end of the input is
-- tested before each byte is read.
continues : ℕ → List Byte → Bool
continues zero bs = true
continues (suc n) (cont ∷ bs) = continues n bs
continues (suc n) _ = false

decode : Byte → List Byte → Decoded
decode ascii rest = scalar 0
decode (lead n) rest with continues (suc n) rest
... | true = scalar (suc n)
... | false = malformed
decode cont rest = malformed
decode bad rest = malformed

-- Bytes consumed after the first one; recovery consumes none.
extra : Decoded → ℕ
extra (scalar n) = n
extra malformed = 0

width : Decoded → ℕ
width d = suc (extra d)

-- Progress: every decode consumes at least one byte, so loops over an input
-- terminate, and recovery consumes exactly one, so no byte is swallowed.
width-positive : ∀ d → 1 ≤ width d
width-positive d = s≤s z≤n

recovery-width : width malformed ≡ 1
recovery-width = refl

continues-length : ∀ n bs → continues n bs ≡ true → n ≤ length bs
continues-length zero bs p = z≤n
continues-length (suc n) (cont ∷ bs) p = s≤s (continues-length n bs p)
continues-length (suc n) [] ()
continues-length (suc n) (ascii ∷ bs) ()
continues-length (suc n) (lead _ ∷ bs) ()
continues-length (suc n) (bad ∷ bs) ()

-- Bounds: a decode never consumes bytes beyond the end of the input.
decode-bounded : ∀ b rest → extra (decode b rest) ≤ length rest
decode-bounded ascii rest = z≤n
decode-bounded cont rest = z≤n
decode-bounded bad rest = z≤n
decode-bounded (lead n) rest with continues (suc n) rest in eq
... | true = continues-length (suc n) rest eq
... | false = z≤n

------------------------------------------------------------------------
-- Scanning a whole input

-- The loop of `valid` and of every client: decode at a position, then move
-- past the bytes that decode consumed. `skip` counts bytes still to pass.
scan : ℕ → List Byte → List Decoded
scan skip [] = []
scan (suc skip) (b ∷ bs) = scan skip bs
scan zero (b ∷ bs) = decode b bs ∷ scan (extra (decode b bs)) bs

total : List Decoded → ℕ
total [] = 0
total (d ∷ ds) = width d + total ds

-- The decoded widths tile the input: each byte, well formed or not, belongs
-- to exactly one result.
scan-tiles : ∀ skip bs → skip ≤ length bs → skip + total (scan skip bs) ≡ length bs
scan-tiles zero [] p = refl
scan-tiles (suc skip) [] ()
scan-tiles (suc skip) (b ∷ bs) (s≤s p) rewrite scan-tiles skip bs p = refl
scan-tiles zero (b ∷ bs) p
  rewrite scan-tiles (extra (decode b bs)) bs (decode-bounded b bs) = refl

scan-covers : ∀ bs → total (scan 0 bs) ≡ length bs
scan-covers bs = scan-tiles 0 bs z≤n

------------------------------------------------------------------------
-- Skipping a complete word of ASCII

ascii-prefix : ℕ → List Byte → Bool
ascii-prefix zero bs = true
ascii-prefix (suc n) (ascii ∷ bs) = ascii-prefix n bs
ascii-prefix (suc n) _ = false

drop : ℕ → List A → List A
drop zero bs = bs
drop (suc n) [] = []
drop (suc n) (_ ∷ bs) = drop n bs

ascii-prefix-bounded : ∀ n bs → ascii-prefix n bs ≡ true → n ≤ length bs
ascii-prefix-bounded zero bs p = z≤n
ascii-prefix-bounded (suc n) [] ()
ascii-prefix-bounded (suc n) (ascii ∷ bs) p = s≤s (ascii-prefix-bounded n bs p)
ascii-prefix-bounded (suc n) (lead _ ∷ bs) ()
ascii-prefix-bounded (suc n) (cont ∷ bs) ()
ascii-prefix-bounded (suc n) (bad ∷ bs) ()

-- Each skipped byte contributes one valid scalar. The suffix starts at the
-- identical decoder position, even when its first byte is malformed.
scan-ascii-prefix : ∀ n bs → ascii-prefix n bs ≡ true →
  scan 0 bs ≡ replicate n (scalar 0) ++ scan 0 (drop n bs)
scan-ascii-prefix zero bs p = refl
scan-ascii-prefix (suc n) [] ()
scan-ascii-prefix (suc n) (ascii ∷ bs) p rewrite scan-ascii-prefix n bs p = refl
scan-ascii-prefix (suc n) (lead _ ∷ bs) ()
scan-ascii-prefix (suc n) (cont ∷ bs) ()
scan-ascii-prefix (suc n) (bad ∷ bs) ()

------------------------------------------------------------------------
-- Decoding inverts encoding

-- A scalar with n continuation bytes.
encode : ℕ → List Byte
encode zero = ascii ∷ []
encode (suc n) = lead n ∷ replicate (suc n) cont

encodeAll : List ℕ → List Byte
encodeAll [] = []
encodeAll (n ∷ ns) = encode n ++ encodeAll ns

continues-replicate : ∀ n rest → continues n (replicate n cont ++ rest) ≡ true
continues-replicate zero rest = refl
continues-replicate (suc n) rest = continues-replicate n rest

-- An encoded scalar decodes to itself whatever follows it.
decode-encode : ∀ n rest →
  decode (lead n) (replicate (suc n) cont ++ rest) ≡ scalar (suc n)
decode-encode n rest rewrite continues-replicate n rest = refl

scan-skip : ∀ n rest → scan n (replicate n cont ++ rest) ≡ scan 0 rest
scan-skip zero rest = refl
scan-skip (suc n) rest = scan-skip n rest

-- Scanning encoded scalars returns exactly those scalars, with no recovery.
scan-encodeAll : ∀ ns → scan 0 (encodeAll ns) ≡ map scalar ns
scan-encodeAll [] = refl
scan-encodeAll (zero ∷ ns) rewrite scan-encodeAll ns = refl
scan-encodeAll (suc n ∷ ns)
  rewrite continues-replicate n (encodeAll ns)
        | scan-skip n (encodeAll ns)
        | scan-encodeAll ns = refl

------------------------------------------------------------------------
-- Truncation is recovered bytewise

continues-short : ∀ k j → continues (suc (k + j)) (replicate k cont) ≡ false
continues-short zero j = refl
continues-short (suc k) j = continues-short k j

-- A sequence that ends before its last continuation byte is malformed.
decode-truncated : ∀ k j → decode (lead (k + j)) (replicate k cont) ≡ malformed
decode-truncated k j rewrite continues-short k j = refl

scan-continuations : ∀ k → scan 0 (replicate k cont) ≡ replicate k malformed
scan-continuations zero = refl
scan-continuations (suc k) rewrite scan-continuations k = refl

-- Each of its bytes is then reported on its own, so all are preserved.
scan-truncated : ∀ k j →
  scan 0 (lead (k + j) ∷ replicate k cont) ≡ replicate (suc k) malformed
scan-truncated k j rewrite continues-short k j | scan-continuations k = refl

-- An interrupted sequence does not swallow the scalar that interrupts it.
_ : scan 0 (lead 1 ∷ cont ∷ ascii ∷ []) ≡ malformed ∷ malformed ∷ scalar 0 ∷ []
_ = refl

-- This is a model of byte classes. It does not prove that the OxCaml decoder
-- refines it, and it leaves out the payload bits: the scalar value, the
-- rejection of overlong encodings, surrogates, and values above U+10FFFF,
-- `encode_into`, and `is_space` are covered by the executable tests, which
-- compare every scalar and seeded byte sequences with the standard library.
