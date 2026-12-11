{-# OPTIONS --safe --without-K #-}

module eval where

open import Agda.Builtin.Nat using (zero; suc; _+_; _-_) renaming (Nat to ℕ)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Char using (Char; primCharToNat)
open import Agda.Builtin.Char.Properties using (primCharToNatInjective)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.String using (String; primStringToList; primStringFromList)
open import Agda.Builtin.String.Properties
  using (primStringToListInjective; primStringFromListInjective)
open import Agda.Builtin.Strict using (primForce; primForceLemma)
open import Agda.Builtin.Word using (Word64; primWord64FromNat; primWord64ToNat)
open import Agda.Builtin.Word.Properties using (primWord64ToNatInjective)

-- A numeral has a ready head. A variable needs the propositional witness.
strict-ready : ∀ (f : ℕ → ℕ) → primForce 2 f ≡ f 2
strict-ready f = refl

strict-witness : ∀ (x : ℕ) (f : ℕ → ℕ) → primForce x f ≡ f x
strict-witness x f = primForceLemma x f

word-zero : primWord64ToNat (primWord64FromNat 0) ≡ 0
word-zero = refl

word-low-boundary : primWord64ToNat (primWord64FromNat 4294967295) ≡ 4294967295
word-low-boundary = refl

word-high-boundary : primWord64ToNat (primWord64FromNat 4294967296) ≡ 4294967296
word-high-boundary = refl

word-largest-nat : primWord64ToNat (primWord64FromNat 4611686018427387903) ≡ 4611686018427387903
word-largest-nat = refl

word-injective-refl : ∀ (word : Word64) →
  primWord64ToNatInjective word word refl ≡ refl
word-injective-refl word = refl

char-code : primCharToNat 'λ' ≡ 955
char-code = refl

char-injective-refl : ∀ (char : Char) →
  primCharToNatInjective char char refl ≡ refl
char-injective-refl char = refl

string-to-list-injective-refl : ∀ (text : String) →
  primStringToListInjective text text refl ≡ refl
string-to-list-injective-refl text = refl

string-from-list-injective-refl : ∀ (chars : List Char) →
  primStringFromListInjective chars chars refl ≡ refl
string-from-list-injective-refl chars = refl

string-list-round-trip : primStringFromList (primStringToList "λ😀") ≡ "λ😀"
string-list-round-trip = refl

list-string-round-trip : primStringToList (primStringFromList ('λ' ∷ [])) ≡ ('λ' ∷ [])
list-string-round-trip = refl

-- Terms name a variable by its distance from the innermost binder (an index);
-- values name it by its distance from the outermost (a level). With n
-- variables in scope the two are related by ⌊ n , x ⌋ = n ∸ suc x.

⌊_,_⌋ : (n x : ℕ) → ℕ
⌊ n , x ⌋ = n - suc x

+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n rewrite +-suc m n = refl

+-∸-cancelˡ : ∀ m n → (m + n) - m ≡ n
+-∸-cancelˡ zero n = refl
+-∸-cancelˡ (suc m) n = +-∸-cancelˡ m n

+-zero : ∀ m → m + 0 ≡ m
+-zero zero = refl
+-zero (suc m) rewrite +-zero m = refl

+-∸-cancelʳ : ∀ m n → (m + n) - n ≡ m
+-∸-cancelʳ m zero rewrite +-zero m = refl
+-∸-cancelʳ m (suc n) rewrite +-suc m n = +-∸-cancelʳ m n

-- A scope of l + suc k variables has l variables outside the one at level l
-- and k inside it.

-- The variable at level l has index k …
level⇒index : ∀ l k → ⌊ l + suc k , l ⌋ ≡ k
level⇒index zero k = refl
level⇒index (suc l) k = level⇒index l k

-- … and the variable at index k has level l, so quoting a value and
-- evaluating the result name the same variable.
index⇒level : ∀ l k → ⌊ l + suc k , k ⌋ ≡ l
index⇒level l k rewrite +-suc l k = +-∸-cancelʳ l k

-- The conversion is an involution on variables in scope.
⌊⌋-involutive : ∀ l k → ⌊ l + suc k , ⌊ l + suc k , l ⌋ ⌋ ≡ l
⌊⌋-involutive l k rewrite level⇒index l k = index⇒level l k

-- The innermost variable has index 0 and the highest level.
innermost : ∀ n → ⌊ suc n , n ⌋ ≡ 0
innermost zero = refl
innermost (suc n) = innermost n

-- Entering a binder shifts every existing index by one and leaves every
-- level unchanged, which is why values need no shifting.
under-binder : ∀ l k → ⌊ suc (l + suc k) , l ⌋ ≡ suc ⌊ l + suc k , l ⌋
under-binder l k rewrite level⇒index l k | +-suc l k = shifted l k
  where
  shifted : ∀ l k → suc (l + k) - l ≡ suc k
  shifted zero k = refl
  shifted (suc l) k = shifted l k

-- This is the arithmetic of variables only. Closures, case trees, and the
-- level normal form are covered by the executable cases and by core.agda.

module Levels where
  open import Agda.Primitive using (Level; lsuc; _⊔_)

  -- Adding an independent atom to a maximum keeps the meaning of its tail.
  independent : ∀ {a b c : Level} →
    Set (a ⊔ (b ⊔ c)) → Set ((a ⊔ b) ⊔ c)
  independent A = A

  -- Repeated atoms still contribute the largest offset.
  repeated : ∀ {a b : Level} →
    Set (a ⊔ (b ⊔ lsuc a)) → Set (lsuc a ⊔ b)
  repeated A = A

------------------------------------------------------------------------
-- Literal case lookup reads only inside the table

-- `literal_branch` searches the sorted literal cases of a case tree and
-- reads `cases` with `Iarray.unsafe_get` at `lower + (upper - lower) / 2`,
-- recursing on `[lower, middle)` or `[middle + 1, upper)`. The model takes
-- the comparison with each key as an input and proves that every index the
-- search reads lies in the range it started with, so a search over
-- `[0, length cases)` never reads outside the table. `/` is Agda's builtin
-- `div-helper`, equal to OCaml's `/` on these non-negative operands. Literal
-- comparison, the work charge, and the branch returned are not modelled;
-- this is not a refinement proof of eval.ml.

open import Agda.Builtin.Nat using (div-helper) renaming (_<_ to _<ᵇ_)
open import Agda.Builtin.Bool using (Bool; true; false)

infix 4 _≤_
data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

≤-refl : ∀ n → n ≤ n
≤-refl zero = z≤n
≤-refl (suc n) = s≤s (≤-refl n)

≤-trans : ∀ {l m n} → l ≤ m → m ≤ n → l ≤ n
≤-trans z≤n q = z≤n
≤-trans (s≤s p) (s≤s q) = s≤s (≤-trans p q)

≤-step : ∀ {m n} → m ≤ n → m ≤ suc n
≤-step z≤n = z≤n
≤-step (s≤s p) = s≤s (≤-step p)

div-bounded : ∀ k m n j → div-helper k m n j ≤ k + n
div-bounded k m zero j rewrite +-zero k = ≤-refl k
div-bounded k m (suc n) zero rewrite +-suc k n = div-bounded (suc k) m n m
div-bounded k m (suc n) (suc j) rewrite +-suc k n = ≤-step (div-bounded k m n j)

middle : ℕ → ℕ → ℕ
middle lower upper = lower + div-helper 0 1 (upper - lower) 1

-- The midpoint of a non-empty range lies inside it.
data Inside (lower upper index : ℕ) : Set where
  inside : lower ≤ index → suc index ≤ upper → Inside lower upper index

middle-inside : ∀ lower upper → suc lower ≤ upper →
  Inside lower upper (middle lower upper)
middle-inside zero (suc upper) nonempty = inside z≤n (half upper)
  where
  half : ∀ n → suc (div-helper 0 1 (suc n) 1) ≤ suc n
  half zero = s≤s z≤n
  half (suc n) = s≤s (div-bounded 1 1 n 1)
middle-inside (suc lower) (suc upper) (s≤s nonempty)
  with middle-inside lower upper nonempty
... | inside from below = inside (s≤s from) (s≤s below)

data Order : Set where
  less equal greater : Order

-- The indices `literal_branch` reads, given how the literal compares with
-- the key at each index.
probes : (ℕ → Order) → (fuel lower upper : ℕ) → List ℕ
probes order zero lower upper = []
probes order (suc fuel) lower upper with lower <ᵇ upper
... | false = []
... | true with order (middle lower upper)
...   | equal = middle lower upper ∷ []
...   | less = middle lower upper ∷ probes order fuel lower (middle lower upper)
...   | greater =
  middle lower upper ∷ probes order fuel (suc (middle lower upper)) upper

data All (P : ℕ → Set) : List ℕ → Set where
  [] : All P []
  _∷_ : ∀ {x xs} → P x → All P xs → All P (x ∷ xs)

widen : ∀ {lower upper lower′ upper′ xs} → lower ≤ lower′ → upper′ ≤ upper →
  All (Inside lower′ upper′) xs → All (Inside lower upper) xs
widen from to [] = []
widen from to (inside low high ∷ rest) =
  inside (≤-trans from low) (≤-trans high to) ∷ widen from to rest

<ᵇ-true : ∀ m n → (m <ᵇ n) ≡ true → suc m ≤ n
<ᵇ-true zero (suc n) p = s≤s z≤n
<ᵇ-true (suc m) (suc n) p = s≤s (<ᵇ-true m n p)

-- Every read lies in the range the search started with.
probes-inside : ∀ order fuel lower upper →
  All (Inside lower upper) (probes order fuel lower upper)
probes-inside order zero lower upper = []
probes-inside order (suc fuel) lower upper with lower <ᵇ upper in nonempty
... | false = []
... | true with middle-inside lower upper (<ᵇ-true lower upper nonempty)
...   | inside from below with order (middle lower upper)
...     | equal = inside from below ∷ []
...     | less =
  inside from below ∷
    widen (≤-refl lower) (≤-trans (≤-step (≤-refl _)) below)
      (probes-inside order fuel lower (middle lower upper))
...     | greater =
  inside from below ∷
    widen (≤-step from) (≤-refl upper)
      (probes-inside order fuel (suc (middle lower upper)) upper)

------------------------------------------------------------------------
-- Literal case lookup finds every present literal

-- The bounds above do not say that the search succeeds. Here the keys of
-- `cases` are a function from index to ℕ that is monotone on the searched
-- range, and the order of the literal with each key is the order on ℕ. The
-- model proves that a search returns only an index whose key equals the
-- literal, and that when the literal is the key at some index of the range,
-- the search returns an index whose key equals it. The OCaml search has no
-- fuel; the model's fuel is any bound on the range length, so a search over
-- `[0, length cases)` with fuel `length cases` behaves like the native one.
-- The model assumes `compare_literals` is a total order with which `cases`
-- is sorted, and it represents literals by natural numbers; the sorting at
-- case-tree construction, text and mixed literals, and the work charge are
-- not modelled. This is not a refinement proof of eval.ml.

open import Agda.Builtin.Maybe using (Maybe; nothing; just)

data ⊥ : Set where

infix 4 _<_
_<_ : ℕ → ℕ → Set
m < n = suc m ≤ n

data Compare (x y : ℕ) : Set where
  less : x < y → Compare x y
  equal : x ≡ y → Compare x y
  greater : y < x → Compare x y

cong-suc : ∀ {m n} → m ≡ n → suc m ≡ suc n
cong-suc refl = refl

compare : ∀ x y → Compare x y
compare zero zero = equal refl
compare zero (suc y) = less (s≤s z≤n)
compare (suc x) zero = greater (s≤s z≤n)
compare (suc x) (suc y) with compare x y
... | less below = less (s≤s below)
... | equal same = equal (cong-suc same)
... | greater above = greater (s≤s above)

search : (ℕ → ℕ) → ℕ → (fuel lower upper : ℕ) → Maybe ℕ
search key x zero lower upper = nothing
search key x (suc fuel) lower upper with lower <ᵇ upper
... | false = nothing
... | true with compare x (key (middle lower upper))
...   | equal _ = just (middle lower upper)
...   | less _ = search key x fuel lower (middle lower upper)
...   | greater _ = search key x fuel (suc (middle lower upper)) upper

data Found (key : ℕ → ℕ) (x : ℕ) : Maybe ℕ → Set where
  found : ∀ index → key index ≡ x → Found key x (just index)

sym : ∀ {A : Set} {a b : A} → a ≡ b → b ≡ a
sym refl = refl

-- A returned index holds the literal.
search-sound : ∀ key x fuel lower upper index →
  search key x fuel lower upper ≡ just index → Found key x (just index)
search-sound key x zero lower upper index ()
search-sound key x (suc fuel) lower upper index with lower <ᵇ upper
... | false = λ ()
... | true with compare x (key (middle lower upper))
...   | equal same = λ where refl → found _ (sym same)
...   | less _ = search-sound key x fuel lower (middle lower upper) index
...   | greater _ = search-sound key x fuel (suc (middle lower upper)) upper index

Sorted : (ℕ → ℕ) → ℕ → ℕ → Set
Sorted key lower upper =
  ∀ i j → lower ≤ i → i ≤ j → j < upper → key i ≤ key j

narrow : ∀ {key lower upper lower′ upper′} → lower ≤ lower′ → upper′ ≤ upper →
  Sorted key lower upper → Sorted key lower′ upper′
narrow from to sorted i j low ordered high =
  sorted i j (≤-trans from low) ordered (≤-trans high to)

<-irrefl : ∀ {n} → n < n → ⊥
<-irrefl (s≤s below) = <-irrefl below

≤-<-trans : ∀ {l m n} → l ≤ m → m < n → l < n
≤-<-trans low high = ≤-trans (s≤s low) high

<-≤-trans : ∀ {l m n} → l < m → m ≤ n → l < n
<-≤-trans low high = ≤-trans low high

-- Either m ≤ n or n < m.
data Split (m n : ℕ) : Set where
  at-most : m ≤ n → Split m n
  above : n < m → Split m n

split : ∀ m n → Split m n
split zero n = at-most z≤n
split (suc m) zero = above (s≤s z≤n)
split (suc m) (suc n) with split m n
... | at-most below = at-most (s≤s below)
... | above over = above (s≤s over)

<ᵇ-false : ∀ m n → (m <ᵇ n) ≡ false → m < n → ⊥
<ᵇ-false zero (suc n) () below
<ᵇ-false (suc m) (suc n) result (s≤s below) = <ᵇ-false m n result below

≡-≤ : ∀ {l m n} → l ≡ m → m ≤ n → l ≤ n
≡-≤ refl below = below

≤-≡ : ∀ {l m n} → l ≤ m → m ≡ n → l ≤ n
≤-≡ below refl = below

-- A present literal is found when the fuel covers the range.
search-complete : ∀ key x fuel lower upper index →
  Sorted key lower upper → lower ≤ index → index < upper → key index ≡ x →
  upper ≤ lower + fuel → Found key x (search key x fuel lower upper)
search-complete key x zero lower upper index sorted low high present covered
  with <-irrefl (≤-trans (≤-<-trans low high) (≤-≡ covered (+-zero lower)))
... | ()
search-complete key x (suc fuel) lower upper index sorted low high present covered
  with lower <ᵇ upper in nonempty
... | false with <ᵇ-false lower upper nonempty (≤-<-trans low high)
...   | ()
search-complete key x (suc fuel) lower upper index sorted low high present covered
    | true with middle-inside lower upper (<ᵇ-true lower upper nonempty)
...   | inside from below with compare x (key (middle lower upper))
...     | equal same = found _ (sym same)
...     | less smaller with split (middle lower upper) index
...       | at-most later with <-irrefl (≤-trans (≡-≤ (cong-suc present) smaller)
                (sorted (middle lower upper) index from later high))
...         | ()
search-complete key x (suc fuel) lower upper index sorted low high present covered
    | true | inside from below | less smaller | above earlier =
  search-complete key x fuel lower (middle lower upper) index
    (narrow (≤-refl lower) (≤-trans (≤-step (≤-refl _)) below) sorted)
    low earlier present (shrink below covered)
  where
  shrink : ∀ {m u l f} → suc m ≤ u → u ≤ l + suc f → m ≤ l + f
  shrink {l = l} {f} (s≤s m≤) u≤ = unsuc (≤-trans (s≤s m≤) (≤-≡ u≤ (+-suc l f)))
    where
    unsuc : ∀ {a b} → suc a ≤ suc b → a ≤ b
    unsuc (s≤s below) = below
search-complete key x (suc fuel) lower upper index sorted low high present covered
    | true | inside from below | greater larger with split index (middle lower upper)
...       | at-most earlier with <-irrefl (≤-trans larger
                (≡-≤ (sym present) (sorted index (middle lower upper) low earlier below)))
...         | ()
search-complete key x (suc fuel) lower upper index sorted low high present covered
    | true | inside from below | greater larger | above later =
  search-complete key x fuel (suc (middle lower upper)) upper index
    (narrow (≤-step from) (≤-refl upper) sorted)
    later high present (grow from covered)
  where
  grow : ∀ {l m u f} → l ≤ m → u ≤ l + suc f → u ≤ suc m + f
  grow {l} {m} {u} {f} l≤m u≤ =
    ≤-trans u≤ (≡-≤ (+-suc l f) (s≤s (plus-mono l≤m)))
    where
    plus-mono : ∀ {a b} → a ≤ b → a + f ≤ b + f
    plus-mono z≤n = ≤-plus _
      where
      ≤-plus : ∀ b → f ≤ b + f
      ≤-plus zero = ≤-refl f
      ≤-plus (suc b) = ≤-step (≤-plus b)
    plus-mono (s≤s below) = s≤s (plus-mono below)

-- The native search over the whole table finds every present literal.
table-complete : ∀ key x length index → Sorted key 0 length →
  index < length → key index ≡ x → Found key x (search key x length 0 length)
table-complete key x length index sorted high present =
  search-complete key x length 0 length index sorted z≤n high present (≤-refl length)

------------------------------------------------------------------------
-- Abstract and opaque definitions are constants outside their scope

-- An `abstract` definition unfolds only inside the abstract block that
-- defines it, and an `opaque` one only where an `unfolding` clause names
-- it. Elsewhere conversion must treat it as a constant, so no check
-- outside the scope can depend on its body. agx refuses both blocks at
-- this commit; a lane is adding them. This section states the rule that
-- the implementation must meet.
--
-- The model has numerals, addition, and references to numbered
-- definitions. A definition is transparent or sealed in a scope. The
-- parameter `sees` says whether a location sees into a scope. It is the
-- enclosing-block test for `abstract` and the `unfolding` set for
-- `opaque`. Evaluation, with fuel, unfolds a sealed definition only when
-- the location of the check sees its scope and otherwise returns a
-- constant. Unfolding a transparent definition keeps the location of the
-- check, as Agda keeps the abstract mode of its environment. The section
-- proves:
--
-- * `hidden-irrelevant`: two signatures that differ only in bodies hidden
--   from a location evaluate every term alike there. So conversion
--   outside a scope cannot tell sealed bodies apart (`convertible-same`).
-- * `sealed-constant` and `sealed-unfolds`: outside its scope a sealed
--   definition is its constant, and inside it is its body.
-- * Evaluated examples: a sealed `d = zero` is not convertible with zero
--   outside its scope, and is inside it. A transparent definition whose
--   body mentions d does not expose d when it unfolds outside.
--
-- The model omits types, metavariables, pattern matching, and how a
-- location is computed from the module structure. It is a specification
-- of the rule, not a proof about `eval.ml` or `unify.ml`.
module SealedDefinitions {Loc Scope : Set} (sees : Loc → Scope → Bool) where
  data Term : Set where
    z : Term
    s : Term → Term
    plus : Term → Term → Term
    ref : ℕ → Term

  data Def : Set where
    transparent : Term → Def
    sealed : Scope → Term → Def

  Sig : Set
  Sig = ℕ → Def

  data Val : Set where
    vz : Val
    vs : Val → Val
    vconst : ℕ → Val
    vplus : Val → Val → Val

  plus-val : Val → Val → Val
  plus-val vz v = v
  plus-val (vs u) v = vs (plus-val u v)
  plus-val (vconst i) v = vplus (vconst i) v
  plus-val (vplus a b) v = vplus (vplus a b) v

  map-s : Maybe Val → Maybe Val
  map-s (just v) = just (vs v)
  map-s nothing = nothing

  both : Maybe Val → Maybe Val → Maybe Val
  both (just u) (just v) = just (plus-val u v)
  both _ _ = nothing

  open-if : Bool → Maybe Val → Maybe Val → Maybe Val
  open-if true body _ = body
  open-if false _ constant = constant

  eval : ℕ → Loc → Sig → Term → Maybe Val
  unfold : ℕ → Loc → Sig → ℕ → Def → Maybe Val

  eval zero l σ t = nothing
  eval (suc f) l σ z = just vz
  eval (suc f) l σ (s t) = map-s (eval f l σ t)
  eval (suc f) l σ (plus t u) = both (eval f l σ t) (eval f l σ u)
  eval (suc f) l σ (ref i) = unfold f l σ i (σ i)

  unfold f l σ i (transparent b) = eval f l σ b
  unfold f l σ i (sealed sc b) = open-if (sees l sc) (eval f l σ b) (just (vconst i))

  -- Two signatures that differ only where l cannot see.
  data Match (l : Loc) : Def → Def → Set where
    same-transparent : ∀ b → Match l (transparent b) (transparent b)
    same-visible : ∀ sc b → sees l sc ≡ true → Match l (sealed sc b) (sealed sc b)
    hidden : ∀ sc b b′ → sees l sc ≡ false → Match l (sealed sc b) (sealed sc b′)

  Outside : Loc → Sig → Sig → Set
  Outside l σ σ′ = ∀ i → Match l (σ i) (σ′ i)

  cong-maybe : ∀ (g : Maybe Val → Maybe Val) {a b} → a ≡ b → g a ≡ g b
  cong-maybe g refl = refl

  cong-both : ∀ {a a′ b b′} → a ≡ a′ → b ≡ b′ → both a b ≡ both a′ b′
  cong-both refl refl = refl

  hidden-irrelevant : ∀ {l σ σ′} → Outside l σ σ′ → ∀ f t → eval f l σ t ≡ eval f l σ′ t
  unfold-irrelevant : ∀ {l σ σ′} → Outside l σ σ′ → ∀ f i {d d′} → Match l d d′ →
    unfold f l σ i d ≡ unfold f l σ′ i d′

  hidden-irrelevant o zero t = refl
  hidden-irrelevant o (suc f) z = refl
  hidden-irrelevant o (suc f) (s t) = cong-maybe map-s (hidden-irrelevant o f t)
  hidden-irrelevant o (suc f) (plus t u) =
    cong-both (hidden-irrelevant o f t) (hidden-irrelevant o f u)
  hidden-irrelevant o (suc f) (ref i) = unfold-irrelevant o f i (o i)

  unfold-irrelevant o f i (same-transparent b) = hidden-irrelevant o f b
  unfold-irrelevant {l} o f i (same-visible sc b p) rewrite p = hidden-irrelevant o f b
  unfold-irrelevant {l} o f i (hidden sc b b′ p) rewrite p = refl

  -- Conversion is agreement of the evaluated forms.
  record _⇔_ (A B : Set) : Set where
    constructor equivalent
    field
      to : A → B
      from : B → A

  trans : ∀ {A : Set} {x y w : A} → x ≡ y → y ≡ w → x ≡ w
  trans refl q = q

  convertible-same : ∀ {l σ σ′} → Outside l σ σ′ → ∀ f t u →
    (eval f l σ t ≡ eval f l σ u) ⇔ (eval f l σ′ t ≡ eval f l σ′ u)
  convertible-same o f t u = equivalent
    (λ p → trans (sym (hidden-irrelevant o f t)) (trans p (hidden-irrelevant o f u)))
    (λ p → trans (hidden-irrelevant o f t) (trans p (sym (hidden-irrelevant o f u))))

  sealed-constant : ∀ {l σ i sc b} f → σ i ≡ sealed sc b → sees l sc ≡ false →
    eval (suc f) l σ (ref i) ≡ just (vconst i)
  sealed-constant {l} {σ} {i} f p q rewrite p | q = refl

  sealed-unfolds : ∀ {l σ i sc b} f → σ i ≡ sealed sc b → sees l sc ≡ true →
    eval (suc f) l σ (ref i) ≡ eval f l σ b
  sealed-unfolds {l} {σ} {i} f p q rewrite p | q = refl

-- One scope; a location is inside it or not.
module SealedExamples where
  open import Agda.Builtin.Unit using (⊤; tt)

  within : Bool → ⊤ → Bool
  within l _ = l

  open SealedDefinitions within

  -- Definition 0 is sealed with body zero; definition 1 is transparent
  -- and returns the successor of definition 0.
  sig : Sig
  sig zero = sealed tt z
  sig (suc zero) = transparent (s (ref 0))
  sig (suc (suc _)) = transparent z

  _ : eval 3 false sig (ref 0) ≡ just (vconst 0)
  _ = refl

  _ : eval 3 true sig (ref 0) ≡ eval 3 true sig z
  _ = refl

  _ : eval 4 false sig (ref 1) ≡ just (vs (vconst 0))
  _ = refl

  _ : eval 4 true sig (ref 1) ≡ just (vs vz)
  _ = refl

  _ : eval 4 false sig (plus (ref 0) (s z)) ≡ just (vplus (vconst 0) (vs vz))
  _ = refl
