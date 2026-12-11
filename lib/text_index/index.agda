{-# OPTIONS --safe --without-K #-}

module index where

open import Agda.Builtin.Nat using (zero; suc; _+_) renaming (Nat to ℕ)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- One line of source is a sequence of decoded items. The index converts
-- between a byte offset in the line and a count of UTF-16 code units, and
-- shortens both walks with checkpoints.

data Item : Set where
  basic : (extra : ℕ) → Item -- U+0000–U+FFFF in suc extra bytes: one unit
  supplementary : Item -- above U+FFFF in four bytes: a surrogate pair
  malformed : Item -- a byte that is not UTF-8: one recovery unit

bytes : Item → ℕ
bytes (basic extra) = suc extra
bytes supplementary = 4
bytes malformed = 1

units : Item → ℕ
units (basic _) = 1
units supplementary = 2
units malformed = 1

infixr 5 _++_

_++_ : List Item → List Item → List Item
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

sum : (Item → ℕ) → List Item → ℕ
sum f [] = 0
sum f (x ∷ xs) = f x + sum f xs

-- The byte offset and the UTF-16 column reached after a run of items.
offset column : List Item → ℕ
offset = sum bytes
column = sum units

+-assoc : ∀ l m n → (l + m) + n ≡ l + (m + n)
+-assoc zero m n = refl
+-assoc (suc l) m n rewrite +-assoc l m n = refl

+-identityʳ : ∀ n → n + 0 ≡ n
+-identityʳ zero = refl
+-identityʳ (suc n) rewrite +-identityʳ n = refl

-- Offsets and columns are prefix sums, so a checkpoint may store both for a
-- prefix and a query may add what it decodes after the checkpoint.
sum-++ : ∀ f xs ys → sum f (xs ++ ys) ≡ sum f xs + sum f ys
sum-++ f [] ys = refl
sum-++ f (x ∷ xs) ys
  rewrite sum-++ f xs ys | +-assoc (f x) (sum f xs) (sum f ys) = refl

------------------------------------------------------------------------
-- From a byte offset to a column

infix 6 _∸?_

-- Subtraction that refuses to go below zero.
_∸?_ : ℕ → ℕ → Maybe ℕ
m ∸? zero = just m
zero ∸? suc n = nothing
suc m ∸? suc n = m ∸? n

m+n∸?m : ∀ m n → (m + n) ∸? m ≡ just n
m+n∸?m zero n = refl
m+n∸?m (suc m) n = m+n∸?m m n

-- `position` counts the units of the items that end at or before the target
-- byte. An item that does not fit before the target stops the walk.
locate : ℕ → List Item → ℕ
locate target [] = 0
locate target (s ∷ ss) with target ∸? bytes s
... | nothing = 0
... | just rest = units s + locate rest ss

-- Starting at a checkpoint (the offset and column of a prefix) gives the same
-- column as walking the whole line.
locate-resume : ∀ xs k ys →
  locate (offset xs + k) (xs ++ ys) ≡ column xs + locate k ys
locate-resume [] k ys = refl
locate-resume (x ∷ xs) k ys
  rewrite +-assoc (bytes x) (offset xs) k
        | m+n∸?m (bytes x) (offset xs + k)
        | locate-resume xs k ys
        | +-assoc (units x) (column xs) (locate k ys) = refl

locate-zero : ∀ ys → locate 0 ys ≡ 0
locate-zero [] = refl
locate-zero (basic _ ∷ ys) = refl
locate-zero (supplementary ∷ ys) = refl
locate-zero (malformed ∷ ys) = refl

-- An offset on an item boundary maps to the column of the items before it.
locate-offset : ∀ xs ys → locate (offset xs) (xs ++ ys) ≡ column xs
locate-offset [] ys = locate-zero ys
locate-offset (x ∷ xs) ys
  rewrite m+n∸?m (bytes x) (offset xs) | locate-offset xs ys = refl

-- An offset inside an item (k < bytes s) clamps backward to the item's start.
locate-clamp : ∀ xs s ys k → k ∸? bytes s ≡ nothing →
  locate (offset xs + k) (xs ++ s ∷ ys) ≡ column xs
locate-clamp xs s ys k inside
  rewrite locate-resume xs k (s ∷ ys) | inside = +-identityʳ (column xs)

------------------------------------------------------------------------
-- From a column to a byte offset

shift : ℕ → Maybe ℕ → Maybe ℕ
shift n nothing = nothing
shift n (just m) = just (n + m)

shift-zero : ∀ m → shift 0 m ≡ m
shift-zero nothing = refl
shift-zero (just m) = refl

shift-shift : ∀ a b m → shift a (shift b m) ≡ shift (a + b) m
shift-shift a b nothing = refl
shift-shift a b (just m) rewrite +-assoc a b m = refl

-- `byte_offset` consumes items until the requested units are used up. It
-- rejects a column past the end of the line and one that would fall between
-- the two units of a surrogate pair.
seek : ℕ → List Item → Maybe ℕ
seek zero ss = just 0
seek (suc c) [] = nothing
seek (suc c) (basic extra ∷ ss) = shift (suc extra) (seek c ss)
seek (suc c) (malformed ∷ ss) = shift 1 (seek c ss)
seek (suc zero) (supplementary ∷ ss) = nothing
seek (suc (suc c)) (supplementary ∷ ss) = shift 4 (seek c ss)

-- Starting at a checkpoint gives the same answer as walking the whole line.
seek-resume : ∀ xs c ys →
  seek (column xs + c) (xs ++ ys) ≡ shift (offset xs) (seek c ys)
seek-resume [] c ys rewrite shift-zero (seek c ys) = refl
seek-resume (basic extra ∷ xs) c ys
  rewrite seek-resume xs c ys | shift-shift (suc extra) (offset xs) (seek c ys) = refl
seek-resume (supplementary ∷ xs) c ys
  rewrite seek-resume xs c ys | shift-shift 4 (offset xs) (seek c ys) = refl
seek-resume (malformed ∷ xs) c ys
  rewrite seek-resume xs c ys | shift-shift 1 (offset xs) (seek c ys) = refl

-- The column after a run of items maps back to the byte offset after it.
seek-column : ∀ xs ys → seek (column xs) (xs ++ ys) ≡ just (offset xs)
seek-column [] ys = refl
seek-column (basic extra ∷ xs) ys rewrite seek-column xs ys = refl
seek-column (supplementary ∷ xs) ys rewrite seek-column xs ys = refl
seek-column (malformed ∷ xs) ys rewrite seek-column xs ys = refl

-- A column between the two units of a surrogate pair is rejected.
seek-split : ∀ xs ys → seek (column xs + 1) (xs ++ supplementary ∷ ys) ≡ nothing
seek-split xs ys = seek-resume xs 1 (supplementary ∷ ys)

-- A column past the end of the line is rejected.
seek-outside : ∀ xs n → seek (column xs + suc n) xs ≡ nothing
seek-outside [] n = refl
seek-outside (basic extra ∷ xs) n rewrite seek-outside xs n = refl
seek-outside (supplementary ∷ xs) n rewrite seek-outside xs n = refl
seek-outside (malformed ∷ xs) n rewrite seek-outside xs n = refl

------------------------------------------------------------------------
-- Round trip

-- Converting an item boundary to a position and back returns the same byte.
round-trip : ∀ xs ys →
  seek (locate (offset xs) (xs ++ ys)) (xs ++ ys) ≡ just (offset xs)
round-trip xs ys rewrite locate-offset xs ys = seek-column xs ys

-- A malformed byte counts as one unit and one byte; the column inside the
-- surrogate pair that follows it is rejected, the column after it is byte 5.
_ : seek 2 (malformed ∷ supplementary ∷ malformed ∷ []) ≡ nothing
_ = refl

_ : seek 3 (malformed ∷ supplementary ∷ malformed ∷ []) ≡ just 5
_ = refl

-- This is a model of one line as a list of items. It does not prove that the
-- OxCaml index refines it: the line table and its binary search, the choice
-- and spacing of checkpoints, the binary search over checkpoint columns,
-- resource limits, and machine integers are covered by the executable tests
-- at every byte alignment. The line endings are modeled below.

------------------------------------------------------------------------
-- Line table

-- `create` reads the source as LF, CR, and other bytes. A CR followed by LF
-- is one ending. It first counts the lines to size `starts` and `ends`, then
-- fills them in a second walk. The model splits a source into a nonempty
-- list of lines, each with the ending that closed it; only the last line has
-- no ending.

data Symbol : Set where
  lf cr other : Symbol

data Ending : Set where
  none line-feed carriage crlf : Ending

record Line : Set where
  constructor line
  field
    body : List Symbol
    ending : Ending

open Line

data Lines : Set where
  last : List Symbol → Lines
  _⨾_ : Line → Lines → Lines

infixr 5 _⨾_

-- Add a byte to the first line.
extend : Symbol → Lines → Lines
extend symbol (last body) = last (symbol ∷ body)
extend symbol (line body ending ⨾ rest) = line (symbol ∷ body) ending ⨾ rest

-- Close an empty first line with an ending.
close : Ending → Lines → Lines
close ending rest = line [] ending ⨾ rest

split : List Symbol → Lines
split [] = last []
split (other ∷ rest) = extend other (split rest)
split (lf ∷ rest) = close line-feed (split rest)
split (cr ∷ lf ∷ rest) = close crlf (split rest)
split (cr ∷ []) = close carriage (split [])
split (cr ∷ other ∷ rest) = close carriage (split (other ∷ rest))
split (cr ∷ cr ∷ rest) = close carriage (split (cr ∷ rest))

-- The counting walk: one more line for each ending, CRLF counted once.
count : List Symbol → ℕ
count [] = 1
count (other ∷ rest) = count rest
count (lf ∷ rest) = suc (count rest)
count (cr ∷ lf ∷ rest) = suc (count rest)
count (cr ∷ []) = suc (count [])
count (cr ∷ other ∷ rest) = suc (count (other ∷ rest))
count (cr ∷ cr ∷ rest) = suc (count (cr ∷ rest))

size : Lines → ℕ
size (last body) = 1
size (first ⨾ rest) = suc (size rest)

size-extend : ∀ symbol table → size (extend symbol table) ≡ size table
size-extend symbol (last body) = refl
size-extend symbol (line body ending ⨾ rest) = refl

cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
cong f refl = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl equality = equality

-- The second walk fills exactly as many lines as the first walk counted, so
-- every write to `starts` and `ends` stays inside the arrays.
split-count : ∀ source → size (split source) ≡ count source
split-count [] = refl
split-count (other ∷ rest) =
  trans (size-extend other (split rest)) (split-count rest)
split-count (lf ∷ rest) = cong suc (split-count rest)
split-count (cr ∷ lf ∷ rest) = cong suc (split-count rest)
split-count (cr ∷ []) = refl
split-count (cr ∷ other ∷ rest) = cong suc (split-count (other ∷ rest))
split-count (cr ∷ cr ∷ rest) = cong suc (split-count (cr ∷ rest))

-- Writing the lines back with their endings gives the source.
append : List Symbol → List Symbol → List Symbol
append [] right = right
append (head ∷ left) right = head ∷ append left right

spell : Ending → List Symbol
spell none = []
spell line-feed = lf ∷ []
spell carriage = cr ∷ []
spell crlf = cr ∷ lf ∷ []

join : Lines → List Symbol
join (last body) = body
join (line body ending ⨾ rest) = append body (append (spell ending) (join rest))

join-extend : ∀ symbol table → join (extend symbol table) ≡ symbol ∷ join table
join-extend symbol (last body) = refl
join-extend symbol (line body ending ⨾ rest) = refl

split-lossless : ∀ source → join (split source) ≡ source
split-lossless [] = refl
split-lossless (other ∷ rest) =
  trans (join-extend other (split rest)) (cong (other ∷_) (split-lossless rest))
split-lossless (lf ∷ rest) = cong (lf ∷_) (split-lossless rest)
split-lossless (cr ∷ lf ∷ rest) =
  cong (λ tail → cr ∷ lf ∷ tail) (split-lossless rest)
split-lossless (cr ∷ []) = refl
split-lossless (cr ∷ other ∷ rest) =
  cong (cr ∷_) (split-lossless (other ∷ rest))
split-lossless (cr ∷ cr ∷ rest) = cong (cr ∷_) (split-lossless (cr ∷ rest))

-- No line body contains an ending byte, so `position` never reports a
-- column that spans two lines.
data Plain : List Symbol → Set where
  [] : Plain []
  other∷_ : ∀ {rest} → Plain rest → Plain (other ∷ rest)

data Bodies : Lines → Set where
  last : ∀ {body} → Plain body → Bodies (last body)
  _⨾_ : ∀ {body ending rest} →
    Plain body → Bodies rest → Bodies (line body ending ⨾ rest)

bodies-extend : ∀ {table} → Bodies table → Bodies (extend other table)
bodies-extend (last plain) = last (other∷ plain)
bodies-extend (plain ⨾ rest) = (other∷ plain) ⨾ rest

split-plain : ∀ source → Bodies (split source)
split-plain [] = last []
split-plain (other ∷ rest) = bodies-extend (split-plain rest)
split-plain (lf ∷ rest) = [] ⨾ split-plain rest
split-plain (cr ∷ lf ∷ rest) = [] ⨾ split-plain rest
split-plain (cr ∷ []) = [] ⨾ last []
split-plain (cr ∷ other ∷ rest) = [] ⨾ split-plain (other ∷ rest)
split-plain (cr ∷ cr ∷ rest) = [] ⨾ split-plain (cr ∷ rest)

-- Every line except the last is closed by a real ending.
data Real : Ending → Set where
  line-feed : Real line-feed
  carriage : Real carriage
  crlf : Real crlf

data Closed : Lines → Set where
  last : ∀ {body} → Closed (last body)
  _⨾_ : ∀ {body ending rest} → Real ending → Closed rest →
    Closed (line body ending ⨾ rest)

closed-extend : ∀ {table} → Closed table → Closed (extend other table)
closed-extend last = last
closed-extend (real ⨾ rest) = real ⨾ rest

split-closed : ∀ source → Closed (split source)
split-closed [] = last
split-closed (other ∷ rest) = closed-extend (split-closed rest)
split-closed (lf ∷ rest) = line-feed ⨾ split-closed rest
split-closed (cr ∷ lf ∷ rest) = crlf ⨾ split-closed rest
split-closed (cr ∷ []) = carriage ⨾ last
split-closed (cr ∷ other ∷ rest) = carriage ⨾ split-closed (other ∷ rest)
split-closed (cr ∷ cr ∷ rest) = carriage ⨾ split-closed (cr ∷ rest)

-- The examples fix the CRLF choice. The model does not prove that `split` is
-- the only decomposition into plain bodies and real endings; it is not,
-- since CR then an empty LF-closed line also spells CRLF. The conformance
-- test in index_test.ml compares the native line starts with this split
-- for every source of up to six LF, CR, and other bytes.
_ : split (cr ∷ lf ∷ []) ≡ (line [] crlf ⨾ last [])
_ = refl

_ : split (lf ∷ cr ∷ []) ≡ (line [] line-feed ⨾ line [] carriage ⨾ last [])
_ = refl

_ : count (cr ∷ cr ∷ lf ∷ other ∷ []) ≡ 3
_ = refl
