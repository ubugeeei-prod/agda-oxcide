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
