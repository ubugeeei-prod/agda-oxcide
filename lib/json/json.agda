{-# OPTIONS --safe --without-K #-}

module json where

open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)

-- The codec reads and writes nested values under a nesting limit. The value
-- model here is the part of JSON that nests: scalars and arrays. Text is a
-- list of tokens: a scalar, an opening bracket, or a closing bracket.

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q

cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
cong f refl = refl

data Value : Set where
  scalar : ℕ → Value
  array : List Value → Value

data Token : Set where
  lit : ℕ → Token
  ⟦ ⟧ : Token

------------------------------------------------------------------------
-- Rendering

-- emit v k writes v in front of the output k that follows it, as the
-- renderer appends to one buffer.
mutual
  emit : Value → List Token → List Token
  emit (scalar n) k = lit n ∷ k
  emit (array vs) k = ⟦ ∷ emits vs (⟧ ∷ k)

  emits : List Value → List Token → List Token
  emits [] k = k
  emits (v ∷ vs) k = emit v (emits vs k)

render : Value → List Token
render v = emit v []

------------------------------------------------------------------------
-- Parsing

-- The parser collects the elements of an array in reverse and reverses them
-- when the array closes.
infixl 5 _ʳ++_

_ʳ++_ : List Value → List Value → List Value
[] ʳ++ ys = ys
(x ∷ xs) ʳ++ ys = xs ʳ++ (x ∷ ys)

reverse : List Value → List Value
reverse xs = xs ʳ++ []

reverse-ʳ++ : ∀ xs ys → reverse (xs ʳ++ ys) ≡ ys ʳ++ xs
reverse-ʳ++ [] ys = refl
reverse-ʳ++ (x ∷ xs) ys = reverse-ʳ++ xs (x ∷ ys)

-- At the end of input exactly one value must be left, outside every array.
finish : (outer : List (List Value)) (acc : List Value) → Maybe Value
finish [] [] = nothing
finish [] (v ∷ []) = just v
finish [] (v ∷ w ∷ acc) = nothing
finish (frame ∷ outer) acc = nothing

-- run ts d outer acc reads ts with d levels of nesting left. acc holds the
-- values of the innermost open array, outer those of the arrays around it.
-- Every value costs one level while it is read, whether or not it is an
-- array, so nesting deeper than the limit is refused instead of followed.
run : List Token → (d : ℕ) (outer : List (List Value)) (acc : List Value) →
  Maybe Value
run [] d outer acc = finish outer acc
run (lit n ∷ ts) zero outer acc = nothing
run (lit n ∷ ts) (suc d) outer acc = run ts (suc d) outer (scalar n ∷ acc)
run (⟦ ∷ ts) zero outer acc = nothing
run (⟦ ∷ ts) (suc d) outer acc = run ts d (acc ∷ outer) []
run (⟧ ∷ ts) d [] acc = nothing
run (⟧ ∷ ts) d (frame ∷ outer) acc =
  run ts (suc d) outer (array (reverse acc) ∷ frame)

-- The root value is at depth 0, so a limit of max leaves suc max levels.
parse : (max-depth : ℕ) → List Token → Maybe Value
parse max ts = run ts (suc max) [] []

------------------------------------------------------------------------
-- Nesting

infix 4 _⊢_ _⊢*_

-- d ⊢ v: the value v can be read with d levels left. suc max ⊢ v says that
-- no value inside v, v included, sits deeper than max.
mutual
  data _⊢_ : ℕ → Value → Set where
    scalar⊢ : ∀ {d n} → suc d ⊢ scalar n
    array⊢ : ∀ {d vs} → d ⊢* vs → suc d ⊢ array vs

  data _⊢*_ : ℕ → List Value → Set where
    []⊢ : ∀ {d} → d ⊢* []
    _∷⊢_ : ∀ {d v vs} → d ⊢ v → d ⊢* vs → d ⊢* (v ∷ vs)

-- Reading a rendered value that fits pushes exactly that value and leaves
-- the parser where it was. An array rebuilds its elements in order because
-- reversing the reversed accumulator gives them back.
mutual
  run-emit : ∀ {d v} k outer acc → d ⊢ v →
    run (emit v k) d outer acc ≡ run k d outer (v ∷ acc)
  run-emit k outer acc scalar⊢ = refl
  run-emit {suc d} {array vs} k outer acc (array⊢ fits) =
    trans (run-emits (⟧ ∷ k) (acc ∷ outer) [] fits)
      (cong (λ xs → run k (suc d) outer (array xs ∷ acc)) (reverse-ʳ++ vs []))

  run-emits : ∀ {d vs} k outer acc → d ⊢* vs →
    run (emits vs k) d outer acc ≡ run k d outer (vs ʳ++ acc)
  run-emits k outer acc []⊢ = refl
  run-emits {vs = v ∷ vs} k outer acc (fit ∷⊢ fits) =
    trans (run-emit (emits vs k) outer acc fit)
      (run-emits k outer (v ∷ acc) fits)

-- Rendering and then parsing returns the value, whenever the value nests no
-- deeper than the parser's limit.
parse-render : ∀ {max v} → suc max ⊢ v → parse max (render v) ≡ just v
parse-render fit = run-emit [] [] [] fit

just-injective : ∀ {v w : Value} → just v ≡ just w → v ≡ w
just-injective refl = refl

-- So two values within the limit that render alike are the same value.
render-injective : ∀ {max v w} → suc max ⊢ v → suc max ⊢ w →
  render v ≡ render w → v ≡ w
render-injective {max} fit-v fit-w same = just-injective
  (trans (sym (parse-render fit-v))
    (trans (cong (parse max) same) (parse-render fit-w)))

------------------------------------------------------------------------
-- The limit holds for every input

-- With no level left, no value is read at all.
exhausted : ∀ v k outer acc → run (emit v k) zero outer acc ≡ nothing
exhausted (scalar n) k outer acc = refl
exhausted (array vs) k outer acc = refl

ʳ++-⊢* : ∀ {d xs ys} → d ⊢* xs → d ⊢* ys → d ⊢* (xs ʳ++ ys)
ʳ++-⊢* []⊢ ys = ys
ʳ++-⊢* (x ∷⊢ xs) ys = ʳ++-⊢* xs (x ∷⊢ ys)

-- The arrays around the innermost one: each was opened one level higher.
data Open : ℕ → List (List Value) → Set where
  root : ∀ {d} → Open d []
  under : ∀ {d frame outer} → suc d ⊢* frame → Open (suc d) outer →
    Open d (frame ∷ outer)

-- The limit the whole parse started with: one more level per open array.
limit : ℕ → List (List Value) → ℕ
limit d [] = d
limit d (frame ∷ outer) = limit (suc d) outer

-- Whatever the parser accepts fits the limit it started with. This is about
-- arbitrary token lists, not only rendered values.
run-bounded : ∀ ts d outer acc {v} → Open d outer → d ⊢* acc →
  run ts d outer acc ≡ just v → limit d outer ⊢ v
run-bounded [] d [] (v ∷ []) root (fit ∷⊢ []⊢) refl = fit
run-bounded (lit n ∷ ts) (suc d) outer acc around fits p =
  run-bounded ts (suc d) outer (scalar n ∷ acc) around (scalar⊢ ∷⊢ fits) p
run-bounded (⟦ ∷ ts) (suc d) outer acc around fits p =
  run-bounded ts d (acc ∷ outer) [] (under fits around) []⊢ p
run-bounded (⟧ ∷ ts) d (frame ∷ outer) acc (under frame-fits around) fits p =
  run-bounded ts (suc d) outer (array (reverse acc) ∷ frame) around
    (array⊢ (ʳ++-⊢* fits []⊢) ∷⊢ frame-fits) p

parse-bounded : ∀ max ts {v} → parse max ts ≡ just v → suc max ⊢ v
parse-bounded max ts p = run-bounded ts (suc max) [] [] root []⊢ p

-- This proves a round trip and a nesting bound for a token-level model of
-- scalars and arrays. It does not model bytes, whitespace, separators,
-- string escapes, UTF-8, number lexemes, objects, the renderer's own limit,
-- or the node and byte budgets, and it does not show that the OxCaml codec
-- implements this machine or the RFC 8259 grammar. It is not a refinement
-- proof.

------------------------------------------------------------------------
-- Surrogate pairs in string escapes

-- `escaped_scalar` reads `\uXXXX`. A high surrogate D800–DBFF must be
-- followed by `\uXXXX` with a low surrogate DC00–DFFF, and the pair
-- becomes 0x10000 + ((high - 0xd800) lsl 10) + low - 0xdc00. The model
-- takes the offsets of the two units within their ranges, high and low
-- below 1024, and proves that the pair value is below 2^20, so the scalar
-- lies in U+10000–U+10FFFF, and that distinct pairs give distinct scalars.
-- It does not model hex digit parsing or the error paths.

open import Agda.Builtin.Nat using (_+_; _*_)

infix 4 _≤_ _<_
data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

_<_ : ℕ → ℕ → Set
m < n = suc m ≤ n

data ⊥ : Set where

infixr 4 _,_
data _×_ (A B : Set) : Set where
  _,_ : A → B → A × B

≤-refl : ∀ n → n ≤ n
≤-refl zero = z≤n
≤-refl (suc n) = s≤s (≤-refl n)

≤-trans : ∀ {l m n} → l ≤ m → m ≤ n → l ≤ n
≤-trans z≤n below = z≤n
≤-trans (s≤s below) (s≤s above) = s≤s (≤-trans below above)

+-monoʳ : ∀ k {m n} → m ≤ n → k + m ≤ k + n
+-monoʳ zero below = below
+-monoʳ (suc k) below = s≤s (+-monoʳ k below)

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

+-monoˡ : ∀ k {m n} → m ≤ n → m + k ≤ n + k
+-monoˡ k {m} {n} below =
  ≤-trans (≡-≤ (+-comm m k)) (≤-trans (+-monoʳ k below) (≡-≤ (+-comm k n)))

*-mono : ∀ k {m n} → m ≤ n → m * k ≤ n * k
*-mono k z≤n = z≤n
*-mono k (s≤s below) = +-monoʳ k (*-mono k below)

-- The offset of the pair within the supplementary planes, for base
-- k = 1024 = 2^10.
pair : ℕ → ℕ → ℕ → ℕ
pair k high low = low + high * k

-- With both offsets below k the pair is below k * k = 2^20, so
-- 0x10000 + pair ≤ 0x10FFFF. Stated for every base so that no large
-- literal is unfolded.
pair-bounded : ∀ k {high low} → high < k → low < k → pair k high low < k * k
pair-bounded (suc k) {high} {low} (s≤s high-max) (s≤s low-max) =
  s≤s (≤-trans (+-monoˡ (high * suc k) low-max)
    (+-monoʳ k (*-mono (suc k) high-max)))

≤-irrefl : ∀ {n} → suc n ≤ n → ⊥
≤-irrefl (s≤s inner) = ≤-irrefl inner

≤-+ʳ : ∀ m n → m ≤ m + n
≤-+ʳ zero n = z≤n
≤-+ʳ (suc m) n = s≤s (≤-+ʳ m n)

-- The supplementary result 0x10000 + pair never equals a unit decoded
-- alone, which is below 0x10000.
pair-supplementary : ∀ base {unit} p → unit < base → (base + p ≡ unit → ⊥)
pair-supplementary base {unit} p below equal =
  ≤-irrefl (≤-trans below (≤-trans (≤-+ʳ base p) (≡-≤ equal)))

-- Unique base-k decomposition: distinct pairs give distinct scalars.
+-cancel : ∀ k {a b} → k + a ≡ k + b → a ≡ b
+-cancel zero equal = equal
+-cancel (suc k) equal = +-cancel k (suc-injective equal)
  where
  suc-injective : ∀ {m n} → suc m ≡ suc n → m ≡ n
  suc-injective refl = refl

interchange : ∀ d k m → d + (k + m) ≡ k + (d + m)
interchange zero k m = refl
interchange (suc d) k m =
  trans (cong suc (interchange d k m)) (sym (+-suc k (d + m)))

⊥-elim : ∀ {A : Set} → ⊥ → A
⊥-elim ()

below-base : ∀ {a k} m → a < k → a ≡ k + m → ⊥
below-base {a} {k} m below equal =
  ≤-irrefl (≤-trans below (≤-trans (≤-+ʳ k m) (≡-≤ (sym equal))))

pair-injective : ∀ k {high low high′ low′} → low < k → low′ < k →
  pair k high low ≡ pair k high′ low′ → (high ≡ high′) × (low ≡ low′)
pair-injective k {zero} {low} {zero} {low′} below below′ equal =
  refl , trans (sym (+-zero low)) (trans equal (+-zero low′))
pair-injective k {zero} {low} {suc high′} {low′} below below′ equal =
  ⊥-elim (below-base (low′ + high′ * k) below
    (trans (sym (+-zero low)) (trans equal (interchange low′ k (high′ * k)))))
pair-injective k {suc high} {low} {zero} {low′} below below′ equal =
  ⊥-elim (below-base (low + high * k) below′
    (trans (sym (+-zero low′)) (trans (sym equal) (interchange low k (high * k)))))
pair-injective k {suc high} {low} {suc high′} {low′} below below′ equal
  with pair-injective k {high} {low} {high′} {low′} below below′
         (+-cancel k (trans (sym (interchange low k (high * k)))
           (trans equal (interchange low′ k (high′ * k)))))
... | same-high , same-low = cong suc same-high , same-low
