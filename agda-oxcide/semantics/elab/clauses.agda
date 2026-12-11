{-# OPTIONS --safe --without-K #-}

module clauses where

open import Agda.Builtin.Nat using (zero; suc; _+_; _*_) renaming (Nat to ℕ)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Equality using (_≡_; refl)
open import Agda.Builtin.Unit using (⊤)

module AliasedEvidence where
  data Empty : Set where

  Positive : ℕ → Set
  Positive zero = Empty
  Positive (suc _) = ⊤

  record NonZero (n : ℕ) : Set where
    field positive : Positive n

  record Multiple (m n : ℕ) : Set where
    constructor multiple
    field
      factor : ℕ
      equation : n ≡ factor * m

  -- A zero factor would force n to zero through the equation field.
  preceding-factor : ∀ {n m} → .{{_ : NonZero n}} → Multiple m n → ℕ
  preceding-factor {.(suc q * m)} {m} (multiple (suc q) refl) = q

  factor-value : preceding-factor {6} {2} {{record {}}} (multiple 3 refl) ≡ 2
  factor-value = refl

record Pair : Set where
  constructor pair
  field first second : ℕ

using-pair : ℕ → ℕ
using-pair n using pair x y ← pair n (suc zero) | total ← x + y = total

using-pair-β : using-pair (suc zero) ≡ suc (suc zero)
using-pair-β = refl

data At : ℕ → Set where
  at : (k : ℕ) → At k

forced-name : ∀ {k} → At k → At k → ℕ
forced-name (at k) (at k) = k

forced-name-β : forced-name (at zero) (at zero) ≡ zero
forced-name-β = refl

module TrailingArguments where
  combine : ℕ → ℕ → ℕ
  combine x zero = x
  combine = λ x y → x + (y + y)

  -- Both arguments reach the shorter clause in telescope order.
  combine-β : combine 3 4 ≡ 11
  combine-β = refl

  certify : (n m : ℕ) → m ≡ m
  certify n zero = refl
  certify n = λ m → refl

  certify-β : certify 3 4 ≡ refl
  certify-β = refl

private
  variable
    A : Set

-- A case tree addresses the arguments and constructor fields it has bound by
-- slot. The environment is a list with the newest slot first; a split puts a
-- constructor's fields in front of it.

infixr 5 _++_

_++_ : List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)

size : List A → ℕ
size [] = 0
size (_ ∷ xs) = suc (size xs)

infix 5 _⟨_⟩

_⟨_⟩ : List A → ℕ → Maybe A
[] ⟨ i ⟩ = nothing
(x ∷ xs) ⟨ zero ⟩ = just x
(x ∷ xs) ⟨ suc i ⟩ = xs ⟨ i ⟩

-- The fields of the matched constructor are found in front …
fields-first : ∀ (fs ρ : List A) i v → fs ⟨ i ⟩ ≡ just v → (fs ++ ρ) ⟨ i ⟩ ≡ just v
fields-first (f ∷ fs) ρ zero v p = p
fields-first (f ∷ fs) ρ (suc i) v p = fields-first fs ρ i v p

-- … and every slot bound earlier is where it was, shifted by their number:
-- a leaf's body can still name every variable bound on the way to it.
earlier-shifted : ∀ (fs ρ : List A) i → (fs ++ ρ) ⟨ size fs + i ⟩ ≡ ρ ⟨ i ⟩
earlier-shifted [] ρ i = refl
earlier-shifted (f ∷ fs) ρ i = earlier-shifted fs ρ i

-- A split grows the environment by the number of fields, so the slot numbers
-- assigned during elaboration are the ones the tree finds when it runs.
size-++ : ∀ (fs ρ : List A) → size (fs ++ ρ) ≡ size fs + size ρ
size-++ [] ρ = refl
size-++ (f ∷ fs) ρ rewrite size-++ fs ρ = refl

-- A constructor without fields leaves the environment as it was.
no-fields : ∀ (ρ : List A) → [] ++ ρ ≡ ρ
no-fields ρ = refl

-- Coverage, the order of splits, and the refinement of types are covered by
-- the executable cases; this proves only that slots are addressed correctly.

module DependentCoverage where
  data Fin : ℕ → Set where
    fzero : {n : ℕ} → Fin (suc n)
    fsuc : {n : ℕ} → Fin n → Fin (suc n)

  rank : {n : ℕ} → Fin n → ℕ
  rank fzero = zero
  rank (fsuc i) = suc (rank i)

  -- Splitting i in the n = zero branch makes its fsuc field or the final
  -- argument empty.
  covered : (n : ℕ) → (i : Fin (suc n)) → Fin (rank i) → ℕ
  covered (suc n) (fsuc i) j = suc zero

  covered-value : covered (suc zero) (fsuc fzero) fzero ≡ suc zero
  covered-value = refl

  data _≤_ : ℕ → ℕ → Set where
    z≤n : {n : ℕ} → zero ≤ n
    s≤s : {m n : ℕ} → m ≤ n → suc m ≤ suc n

  -- The constructor index makes m a successor, so a proof of m ≤ zero
  -- cannot appear in the n = zero branch.
  weaken : {m n : ℕ} → Fin m → .(m ≤ n) → Fin n
  weaken {n = suc n} fzero _ = fzero
  weaken {n = suc n} (fsuc i) _ = fzero

  weaken-value : rank (weaken {m = 1} {n = 1} fzero (s≤s z≤n)) ≡ zero
  weaken-value = refl

------------------------------------------------------------------------
-- Split order decides which open calls reduce

-- Clause compilation keeps a matrix: each remaining clause has its pending
-- (pattern, value) pairs. Agda splits at the leftmost constructor pattern
-- of the first remaining clause; a split constructor's field pairs take its
-- place (`in-place`). agx once appended them at the end (`append`). The
-- model represents constructors by numbers, values as constructor trees
-- with `neutral` leaves for stuck terms, and eta-expands a neutral value at
-- a record constructor pattern. It proves that both orders agree with
-- first-match semantics on closed arguments (`closed-first-match`), so the
-- order matters only for open calls, and it computes the call from
-- decision 0419 that pinned Agda 2.8.0 leaves stuck and the append order
-- reduces. The model gives each row its own copy of the values and assumes
-- the rows agree on them; it omits types, absurd and literal patterns, and
-- the case-tree data structure. It is a specification of the split order,
-- not a refinement proof of clauses.ml; the owned fixtures
-- split_order_fields.agda and split_order_stuck.agda are the executable
-- conformance checks.

module SplitOrder where
  open import Agda.Builtin.Bool using (Bool; true; false)
  open import Agda.Builtin.Nat using (_==_)
  open import Agda.Builtin.Sigma using (Σ; _,_)

  infixr 4 _×_
  _×_ : Set → Set → Set
  A × B = Σ A (λ _ → B)

  data Pat : Set where
    var : Pat
    pcon : ℕ → List Pat → Pat

  data Val : Set where
    neutral : Val
    vcon : ℕ → List Val → Val

  Cell : Set
  Cell = Pat × Val

  Row : Set
  Row = ℕ × List Cell

  infixr 6 _∧_
  _∧_ : Bool → Bool → Bool
  true ∧ b = b
  false ∧ b = false

  match : Pat → Val → Bool
  matches : List Pat → List Val → Bool
  match var v = true
  match (pcon c ps) neutral = false
  match (pcon c ps) (vcon d vs) = (c == d) ∧ matches ps vs
  matches [] [] = true
  matches [] (v ∷ vs) = false
  matches (p ∷ ps) [] = false
  matches (p ∷ ps) (v ∷ vs) = match p v ∧ matches ps vs

  all : (Cell → Bool) → List Cell → Bool
  all f [] = true
  all f (x ∷ xs) = f x ∧ all f xs

  pair-holds : Cell → Bool
  pair-holds (p , v) = match p v

  data Result : Set where
    matched : ℕ → Result
    no-match stuck out-of-fuel : Result

  -- The reference semantics: the first clause whose patterns all match.
  first-match : List Row → Result
  first-match [] = no-match
  first-match ((k , xs) ∷ rows) with all pair-holds xs
  ... | true = matched k
  ... | false = first-match rows

  -- The leftmost constructor pattern of a row and the pair holding it.
  locate : List Cell → Maybe (ℕ × Cell)
  locate [] = nothing
  locate ((pcon c ps , v) ∷ xs) = just (zero , (pcon c ps , v))
  locate ((var , v) ∷ xs) with locate xs
  ... | nothing = nothing
  ... | just (i , x) = just (suc i , x)

  cut : ℕ → List Cell → Maybe (List Cell × Cell × List Cell)
  cut i [] = nothing
  cut zero (x ∷ xs) = just ([] , x , xs)
  cut (suc i) (x ∷ xs) with cut i xs
  ... | nothing = nothing
  ... | just (pre , y , post) = just (x ∷ pre , y , post)

  data Mode : Set where
    in-place append : Mode

  place : Mode → List Cell → List Cell → List Cell → List Cell
  place in-place pre fields post = pre ++ (fields ++ post)
  place append pre fields post = pre ++ (post ++ fields)

  zip-exact : List Pat → List Val → Maybe (List Cell)
  zip-exact [] [] = just []
  zip-exact [] (v ∷ vs) = nothing
  zip-exact (p ∷ ps) [] = nothing
  zip-exact (p ∷ ps) (v ∷ vs) with zip-exact ps vs
  ... | nothing = nothing
  ... | just zs = just ((p , v) ∷ zs)

  vars : List Val → List Cell
  vars [] = []
  vars (v ∷ vs) = (var , v) ∷ vars vs

  data Split : Set where
    mismatch unchanged : Split
    fields : List Cell → Split

  -- How one pair responds to a split at its position.
  split-pair : Pat → Val → Split
  split-pair p neutral = unchanged
  split-pair var (vcon d ws) = fields (vars ws)
  split-pair (pcon c ps) (vcon d ws) with c == d
  ... | false = mismatch
  ... | true with zip-exact ps ws
  ...   | nothing = mismatch
  ...   | just zs = fields zs

  data Step : Set where
    dropped : Step
    kept : List Cell → Step

  step-row : Mode → ℕ → List Cell → Step
  step-row mode i xs with cut i xs
  ... | nothing = kept xs
  ... | just (pre , (p , v) , post) with split-pair p v
  ...   | mismatch = dropped
  ...   | unchanged = kept xs
  ...   | fields zs = kept (place mode pre zs post)

  step : Mode → ℕ → List Row → List Row
  step mode i [] = []
  step mode i ((k , xs) ∷ rows) with step-row mode i xs
  ... | dropped = step mode i rows
  ... | kept ys = (k , ys) ∷ step mode i rows

  -- Eta expansion of a neutral record value: one neutral per field.
  neutrals : List Pat → List Val
  neutrals [] = []
  neutrals (p ∷ ps) = neutral ∷ neutrals ps

  set-value : ℕ → Val → List Cell → List Cell
  set-value i w [] = []
  set-value zero w ((p , v) ∷ xs) = (p , w) ∷ xs
  set-value (suc i) w (x ∷ xs) = x ∷ set-value i w xs

  eta : ℕ → Val → List Row → List Row
  eta i w [] = []
  eta i w ((k , xs) ∷ rows) = (k , set-value i w xs) ∷ eta i w rows

  -- Case-tree evaluation of the matrix; `record?` marks eta records.
  eval : (ℕ → Bool) → Mode → ℕ → List Row → Result
  eval record? mode zero rows = out-of-fuel
  eval record? mode (suc fuel) [] = no-match
  eval record? mode (suc fuel) ((k , xs) ∷ rows) with locate xs
  ... | nothing = matched k
  ... | just (i , (p , vcon d ws)) = eval record? mode fuel (step mode i ((k , xs) ∷ rows))
  ... | just (i , (var , neutral)) = stuck
  ... | just (i , (pcon c ps , neutral)) with record? c
  ...   | false = stuck
  ...   | true =
    eval record? mode fuel (step mode i (eta i (vcon c (neutrals ps)) ((k , xs) ∷ rows)))

  ----------------------------------------------------------------------
  -- The call of decision 0419

  -- true false nothing just raised checked q
  ⊤′ ⊥′ none some raised checked q : ℕ
  ⊤′ = 0
  ⊥′ = 1
  none = 2
  some = 3
  raised = 4
  checked = 5
  q = 6

  is-q : ℕ → Bool
  is-q c = c == q

  -- h x raised = true
  -- h (q (just b)) (checked true) = b
  -- h (q nothing) (checked true) = true
  -- h x (checked false) = false
  h : Val → Val → List Row
  h x c =
    (1 , (var , x) ∷ (pcon raised [] , c) ∷ []) ∷
    (2 , (pcon q (pcon some (var ∷ []) ∷ []) , x) ∷ (pcon checked (pcon ⊤′ [] ∷ []) , c) ∷ []) ∷
    (3 , (pcon q (pcon none [] ∷ []) , x) ∷ (pcon checked (pcon ⊤′ [] ∷ []) , c) ∷ []) ∷
    (4 , (var , x) ∷ (pcon checked (pcon ⊥′ [] ∷ []) , c) ∷ []) ∷
    []

  checked-false : Val
  checked-false = vcon checked (vcon ⊥′ [] ∷ [])

  -- Agda's order splits the record field before the Bool: the call is stuck.
  open-stuck : eval is-q in-place 10 (h neutral checked-false) ≡ stuck
  open-stuck = refl

  -- Appending the fields splits the Bool first and reaches the last clause.
  open-append : eval is-q append 10 (h neutral checked-false) ≡ matched 4
  open-append = refl

  -- With the record's field known, both orders reach the last clause.
  known-field : ∀ mode →
    eval is-q mode 10 (h (vcon q (vcon none [] ∷ [])) checked-false) ≡ matched 4
  known-field in-place = refl
  known-field append = refl

  ----------------------------------------------------------------------
  -- Both orders agree with first-match semantics on closed arguments

  closed : Val → Bool
  closed-all : List Val → Bool
  closed neutral = false
  closed (vcon d vs) = closed-all vs
  closed-all [] = true
  closed-all (v ∷ vs) = closed v ∧ closed-all vs

  pair-closed : Cell → Bool
  pair-closed (p , v) = closed v

  rows-closed : List Row → Bool
  rows-closed [] = true
  rows-closed ((k , xs) ∷ rows) = all pair-closed xs ∧ rows-closed rows

  data _⊎_ (A B : Set) : Set where
    inj₁ : A → A ⊎ B
    inj₂ : B → A ⊎ B

  data ⊥ : Set where

  ∧-false : ∀ b → (b ∧ false) ≡ false
  ∧-false true = refl
  ∧-false false = refl

  ∧-assoc : ∀ a b c → ((a ∧ b) ∧ c) ≡ (a ∧ (b ∧ c))
  ∧-assoc true b c = refl
  ∧-assoc false b c = refl

  ∧-comm : ∀ a b → (a ∧ b) ≡ (b ∧ a)
  ∧-comm true true = refl
  ∧-comm true false = refl
  ∧-comm false true = refl
  ∧-comm false false = refl

  ∧-left : ∀ {a b} → (a ∧ b) ≡ true → a ≡ true
  ∧-left {true} p = refl
  ∧-left {false} ()

  ∧-right : ∀ {a b} → (a ∧ b) ≡ true → b ≡ true
  ∧-right {true} p = p
  ∧-right {false} ()

  cong : ∀ {X Y : Set} (f : X → Y) {x y} → x ≡ y → f x ≡ f y
  cong f refl = refl

  trans : ∀ {X : Set} {x y z : X} → x ≡ y → y ≡ z → x ≡ z
  trans refl q = q

  sym : ∀ {X : Set} {x y : X} → x ≡ y → y ≡ x
  sym refl = refl

  all-++ : ∀ f xs ys → all f (xs ++ ys) ≡ (all f xs ∧ all f ys)
  all-++ f [] ys = refl
  all-++ f (x ∷ xs) ys rewrite all-++ f xs ys = sym (∧-assoc (f x) (all f xs) (all f ys))

  -- A split position reassembles the row.
  cut-sound : ∀ i xs {pre x post} → cut i xs ≡ just (pre , x , post) →
    xs ≡ pre ++ (x ∷ post)
  cut-sound i [] ()
  cut-sound zero (x ∷ xs) refl = refl
  cut-sound (suc i) (x ∷ xs) found with cut i xs in at
  cut-sound (suc i) (x ∷ xs) () | nothing
  cut-sound (suc i) (x ∷ xs) refl | just (pre , y , post) = cong (x ∷_) (cut-sound i xs at)

  -- Placing the fields anywhere keeps the conjunction of the row.
  all-place : ∀ f mode pre zs post →
    all f (place mode pre zs post) ≡ (all f pre ∧ (all f zs ∧ all f post))
  all-place f in-place pre zs post
    rewrite all-++ f pre (zs ++ post) | all-++ f zs post = refl
  all-place f append pre zs post
    rewrite all-++ f pre (post ++ zs) | all-++ f post zs | ∧-comm (all f post) (all f zs) = refl

  all-cut : ∀ f pre x post → all f (pre ++ (x ∷ post)) ≡ (all f pre ∧ (f x ∧ all f post))
  all-cut f pre x post = all-++ f pre (x ∷ post)

  vars-hold : ∀ ws → all pair-holds (vars ws) ≡ true
  vars-hold [] = refl
  vars-hold (w ∷ ws) = vars-hold ws

  vars-closed : ∀ ws → all pair-closed (vars ws) ≡ closed-all ws
  vars-closed [] = refl
  vars-closed (w ∷ ws) rewrite vars-closed ws = refl

  zip-none : ∀ ps ws → zip-exact ps ws ≡ nothing → matches ps ws ≡ false
  zip-none [] [] ()
  zip-none [] (w ∷ ws) refl = refl
  zip-none (p ∷ ps) [] refl = refl
  zip-none (p ∷ ps) (w ∷ ws) none with zip-exact ps ws in at
  ... | nothing rewrite zip-none ps ws at = ∧-false (match p w)
  zip-none (p ∷ ps) (w ∷ ws) () | just zs

  zip-holds : ∀ ps ws {zs} → zip-exact ps ws ≡ just zs → all pair-holds zs ≡ matches ps ws
  zip-holds [] [] refl = refl
  zip-holds [] (w ∷ ws) ()
  zip-holds (p ∷ ps) [] ()
  zip-holds (p ∷ ps) (w ∷ ws) found with zip-exact ps ws in at
  zip-holds (p ∷ ps) (w ∷ ws) () | nothing
  zip-holds (p ∷ ps) (w ∷ ws) refl | just zs = cong (match p w ∧_) (zip-holds ps ws at)

  zip-closed : ∀ ps ws {zs} → zip-exact ps ws ≡ just zs → all pair-closed zs ≡ closed-all ws
  zip-closed [] [] refl = refl
  zip-closed [] (w ∷ ws) ()
  zip-closed (p ∷ ps) [] ()
  zip-closed (p ∷ ps) (w ∷ ws) found with zip-exact ps ws in at
  zip-closed (p ∷ ps) (w ∷ ws) () | nothing
  zip-closed (p ∷ ps) (w ∷ ws) refl | just zs = cong (closed w ∧_) (zip-closed ps ws at)

  -- What a pair's split says about the pair.
  data SplitSpec (p : Pat) (v : Val) : Split → Set where
    mismatch-spec : match p v ≡ false → SplitSpec p v mismatch
    unchanged-spec : SplitSpec p v unchanged
    fields-spec : ∀ {zs} → all pair-holds zs ≡ match p v →
      all pair-closed zs ≡ closed v → SplitSpec p v (fields zs)

  split-spec : ∀ p v → SplitSpec p v (split-pair p v)
  split-spec var neutral = unchanged-spec
  split-spec (pcon c ps) neutral = unchanged-spec
  split-spec var (vcon d ws) = fields-spec (vars-hold ws) (vars-closed ws)
  split-spec (pcon c ps) (vcon d ws) with c == d in same
  ... | false = mismatch-spec (cong (_∧ matches ps ws) same)
  ... | true with zip-exact ps ws in at
  ...   | nothing =
    mismatch-spec (trans (cong (_∧ matches ps ws) same) (zip-none ps ws at))
  ...   | just zs =
    fields-spec (trans (zip-holds ps ws at) (sym (cong (_∧ matches ps ws) same)))
      (zip-closed ps ws at)

  -- What a row's step says about the row.
  data StepSpec (xs : List Cell) : Step → Set where
    dropped-spec : all pair-holds xs ≡ false → StepSpec xs dropped
    kept-spec : ∀ {ys} → all pair-holds ys ≡ all pair-holds xs →
      (all pair-closed xs ≡ true → all pair-closed ys ≡ true) → StepSpec xs (kept ys)

  keep-closed : ∀ pre p v post zs mode →
    all pair-closed zs ≡ closed v →
    all pair-closed (pre ++ ((p , v) ∷ post)) ≡ true →
    all pair-closed (place mode pre zs post) ≡ true
  keep-closed pre p v post zs mode same whole
    rewrite all-place pair-closed mode pre zs post | same
          | sym (all-cut pair-closed pre (p , v) post) = whole

  step-spec : ∀ mode i xs → StepSpec xs (step-row mode i xs)
  step-spec mode i xs with cut i xs in at
  ... | nothing = kept-spec refl (λ c → c)
  ... | just (pre , (p , v) , post) with split-pair p v | split-spec p v
  ...   | mismatch | mismatch-spec no
    rewrite cut-sound i xs at =
    dropped-spec
      (trans (all-cut pair-holds pre (p , v) post)
        (trans (cong (λ b → all pair-holds pre ∧ (b ∧ all pair-holds post)) no)
          (∧-false (all pair-holds pre))))
  ...   | unchanged | unchanged-spec = kept-spec refl (λ c → c)
  ...   | fields zs | fields-spec holds-zs closed-zs
    rewrite cut-sound i xs at =
    kept-spec
      (trans (all-place pair-holds mode pre zs post)
        (trans (cong (λ b → all pair-holds pre ∧ (b ∧ all pair-holds post)) holds-zs)
          (sym (all-cut pair-holds pre (p , v) post))))
      (keep-closed pre p v post zs mode closed-zs)

  -- A step keeps the first match and closedness.
  step-first : ∀ mode i rows → first-match (step mode i rows) ≡ first-match rows
  step-first mode i [] = refl
  step-first mode i ((k , xs) ∷ rows) with step-row mode i xs | step-spec mode i xs
  ... | dropped | dropped-spec no rewrite no = step-first mode i rows
  ... | kept ys | kept-spec same closes rewrite same with all pair-holds xs
  ...   | true = refl
  ...   | false = step-first mode i rows

  step-closed : ∀ mode i rows → rows-closed rows ≡ true → rows-closed (step mode i rows) ≡ true
  step-closed mode i [] c = refl
  step-closed mode i ((k , xs) ∷ rows) c with step-row mode i xs | step-spec mode i xs
  ... | dropped | dropped-spec no = step-closed mode i rows (∧-right c)
  ... | kept ys | kept-spec same closes =
    cong₂∧ (closes (∧-left c)) (step-closed mode i rows (∧-right c))
    where
    cong₂∧ : ∀ {a b} → a ≡ true → b ≡ true → (a ∧ b) ≡ true
    cong₂∧ refl refl = refl

  -- With no constructor pattern left, every pair of the row matches.
  locate-none : ∀ xs → locate xs ≡ nothing → all pair-holds xs ≡ true
  locate-none [] refl = refl
  locate-none ((pcon c ps , v) ∷ xs) ()
  locate-none ((var , v) ∷ xs) none with locate xs in at
  ... | nothing = locate-none xs at
  locate-none ((var , v) ∷ xs) () | just _

  -- The located pair is one of the row's pairs, so its value is closed.
  locate-closed : ∀ xs {i p v} → locate xs ≡ just (i , (p , v)) →
    all pair-closed xs ≡ true → closed v ≡ true
  locate-closed [] ()
  locate-closed ((pcon c ps , v) ∷ xs) refl cl = ∧-left cl
  locate-closed ((var , w) ∷ xs) found cl with locate xs in at
  locate-closed ((var , w) ∷ xs) () cl | nothing
  locate-closed ((var , w) ∷ xs) refl cl | just (j , (p′ , v′)) =
    locate-closed xs at (∧-right cl)

  first-closed : ∀ {k xs rows} → rows-closed ((k , xs) ∷ rows) ≡ true → all pair-closed xs ≡ true
  first-closed c = ∧-left c

  -- On closed arguments, either order returns the first matching clause.
  closed-first-match : ∀ record? mode fuel rows → rows-closed rows ≡ true →
    (eval record? mode fuel rows ≡ out-of-fuel) ⊎ (eval record? mode fuel rows ≡ first-match rows)
  closed-first-match record? mode zero rows c = inj₁ refl
  closed-first-match record? mode (suc fuel) [] c = inj₂ refl
  closed-first-match record? mode (suc fuel) ((k , xs) ∷ rows) c with locate xs in at
  ... | nothing rewrite locate-none xs at = inj₂ refl
  ... | just (i , (p , vcon d ws))
    with closed-first-match record? mode fuel (step mode i ((k , xs) ∷ rows))
           (step-closed mode i ((k , xs) ∷ rows) c)
  ...   | inj₁ out = inj₁ out
  ...   | inj₂ same = inj₂ (trans same (step-first mode i ((k , xs) ∷ rows)))
  closed-first-match record? mode (suc fuel) ((k , xs) ∷ rows) c | just (i , (p , neutral))
    with locate-closed xs at (first-closed {k} {xs} {rows} c)
  ... | ()
