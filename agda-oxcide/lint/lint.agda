{-# OPTIONS --safe --without-K #-}

module lint where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ; _-_ to _∸_)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Equality using (_≡_; refl)

-- Lint walks the source once from left to right, reports byte ranges, keeps
-- at most a fixed number of them, and counts all of them.

infix 4 _≤_

data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

≤-refl : ∀ {n} → n ≤ n
≤-refl {zero} = z≤n
≤-refl {suc n} = s≤s ≤-refl

≤-trans : ∀ {l m n} → l ≤ m → m ≤ n → l ≤ n
≤-trans z≤n q = z≤n
≤-trans (s≤s p) (s≤s q) = s≤s (≤-trans p q)

m≤m+n : ∀ m n → m ≤ m + n
m≤m+n zero n = z≤n
m≤m+n (suc m) n = s≤s (m≤m+n m n)

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

+-assoc : ∀ l m n → (l + m) + n ≡ l + (m + n)
+-assoc zero m n = refl
+-assoc (suc l) m n rewrite +-assoc l m n = refl

+-identityʳ : ∀ n → n + 0 ≡ n
+-identityʳ zero = refl
+-identityʳ (suc n) rewrite +-identityʳ n = refl

------------------------------------------------------------------------
-- Ranges are in source order, disjoint, and inside the source

-- A diagnostic covers `length` bytes from byte `start`.
data Range : Set where
  ⟨_,_⟩ : (start length : ℕ) → Range

-- The source as lint sees it: stretches with nothing to report, and stretches
-- that one diagnostic covers whole (a visible goal, or the trailing blanks
-- the format would remove). A reported stretch is never empty.
data Piece : Set where
  skip : ℕ → Piece  -- n bytes
  mark : ℕ → Piece  -- suc n bytes

size : List Piece → ℕ
size [] = 0
size (skip n ∷ ps) = n + size ps
size (mark n ∷ ps) = suc n + size ps

-- A missing final line end is reported as the empty range at the end.
eof : (missing : Bool) (o : ℕ) → List Range
eof false o = []
eof true o = ⟨ o , 0 ⟩ ∷ []

-- `missing` says that the source lacks its final line end; `o` is the byte
-- offset reached so far.
scan : (missing : Bool) (o : ℕ) → List Piece → List Range
scan missing o [] = eof missing o
scan missing o (skip n ∷ ps) = scan missing (o + n) ps
scan missing o (mark n ∷ ps) = ⟨ o , suc n ⟩ ∷ scan missing (o + suc n) ps

infixr 5 _∷_

-- Ordered lo hi rs: every range lies between byte lo and byte hi, and each
-- one ends before the next begins.
data Ordered : ℕ → ℕ → List Range → Set where
  [] : ∀ {lo hi} → lo ≤ hi → Ordered lo hi []
  _∷_ : ∀ {lo hi s l rs} → lo ≤ s → Ordered (s + l) hi rs →
    Ordered lo hi (⟨ s , l ⟩ ∷ rs)

lower : ∀ {lo′ lo hi rs} → lo′ ≤ lo → Ordered lo hi rs → Ordered lo′ hi rs
lower q ([] p) = [] (≤-trans q p)
lower q (p ∷ rest) = ≤-trans q p ∷ rest

-- Diagnostics come out in source order, never overlap, and never point
-- outside the source, wherever the scan starts.
scan-ordered : ∀ missing o ps → Ordered o (o + size ps) (scan missing o ps)
scan-ordered false o [] = [] (m≤m+n o 0)
scan-ordered true o [] = ≤-refl ∷ [] ≤-refl
scan-ordered missing o (skip n ∷ ps) rewrite sym (+-assoc o n (size ps)) =
  lower (m≤m+n o n) (scan-ordered missing (o + n) ps)
scan-ordered missing o (mark n ∷ ps) rewrite sym (+-assoc o (suc n) (size ps)) =
  ≤-refl ∷ scan-ordered missing (o + suc n) ps

-- A style or goal diagnostic covers at least one byte.
data Inhabited : List Range → Set where
  [] : Inhabited []
  suc∷_ : ∀ {s l rs} → Inhabited rs → Inhabited (⟨ s , suc l ⟩ ∷ rs)

scan-inhabited : ∀ o ps → Inhabited (scan false o ps)
scan-inhabited o [] = []
scan-inhabited o (skip n ∷ ps) = scan-inhabited (o + n) ps
scan-inhabited o (mark n ∷ ps) = suc∷ scan-inhabited (o + suc n) ps

infixr 5 _++_

_++_ : List Range → List Range → List Range
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

-- The one empty range is the missing final line end. It is reported last and
-- sits exactly at the end of the source, where the format inserts the fix.
scan-missing : ∀ o ps →
  scan true o ps ≡ scan false o ps ++ (⟨ o + size ps , 0 ⟩ ∷ [])
scan-missing o [] rewrite +-identityʳ o = refl
scan-missing o (skip n ∷ ps) rewrite sym (+-assoc o n (size ps)) =
  scan-missing (o + n) ps
scan-missing o (mark n ∷ ps)
  rewrite sym (+-assoc o (suc n) (size ps)) | scan-missing (o + suc n) ps = refl

------------------------------------------------------------------------
-- Truncation keeps a prefix and never hides that issues exist

length : List Range → ℕ
length [] = 0
length (r ∷ rs) = suc (length rs)

take : ℕ → List Range → List Range
take zero rs = []
take (suc m) [] = []
take (suc m) (r ∷ rs) = r ∷ take m rs

record Report : Set where
  constructor report
  field
    retained : List Range
    total omitted : ℕ

inspect : (limit : ℕ) → List Range → Report
inspect limit rs = report (take limit rs) (length rs) (length rs ∸ limit)

-- Classification uses the total issue count, not the retained diagnostics.
clean : Report → Bool
clean (report retained zero omitted) = true
clean (report retained (suc total) omitted) = false

-- Retained messages are bounded by the limit …
take-length : ∀ m rs → length (take m rs) ≤ m
take-length zero rs = z≤n
take-length (suc m) [] = z≤n
take-length (suc m) (r ∷ rs) = s≤s (take-length m rs)

-- … every issue is either retained or counted as omitted …
take-total : ∀ m rs → length (take m rs) + (length rs ∸ m) ≡ length rs
take-total zero rs = refl
take-total (suc m) [] = refl
take-total (suc m) (r ∷ rs) rewrite take-total m rs = refl

Ordered⇒≤ : ∀ {lo hi rs} → Ordered lo hi rs → lo ≤ hi
Ordered⇒≤ ([] p) = p
Ordered⇒≤ (_∷_ {s = s} {l = l} p rest) =
  ≤-trans p (≤-trans (m≤m+n s l) (Ordered⇒≤ rest))

-- … and what is retained is still in source order inside the source.
take-ordered : ∀ m {lo hi rs} → Ordered lo hi rs → Ordered lo hi (take m rs)
take-ordered zero p = [] (Ordered⇒≤ p)
take-ordered (suc m) ([] p) = [] p
take-ordered (suc m) (p ∷ rest) = p ∷ take-ordered m rest

-- Input with an issue stays dirty under every limit, including zero …
dirty : ∀ limit r rs → clean (inspect limit (r ∷ rs)) ≡ false
dirty limit r rs = refl

-- … so a clean report means that nothing at all was found.
clean⇒[] : ∀ limit rs → clean (inspect limit rs) ≡ true → rs ≡ []
clean⇒[] limit [] p = refl
clean⇒[] limit (r ∷ rs) ()

-- This models the walk and the truncation only. It does not prove that the
-- scanner finds every goal or trailing blank, that line and column numbers
-- match the byte offsets, or that each fix is the format's edit. It is not a
-- refinement proof of the OxCaml code; the executable cases cover those.
