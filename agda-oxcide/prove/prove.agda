{-# OPTIONS --safe --without-K #-}
module prove where
open import Agda.Builtin.Equality using (_≡_; refl)
record Candidate (A : Set) : Set where
  constructor candidate
  field term : A

-- Publication requires a checked inhabitant, not an untyped search proposal.
publish : {A : Set} → Candidate A → A
publish checked = Candidate.term checked
identity-candidate : (A : Set) → Candidate (A → A)
identity-candidate A = candidate (λ value → value)
identity-behavior : (A : Set) (value : A) → publish (identity-candidate A) value ≡ value
identity-behavior A value = refl

------------------------------------------------------------------------
-- Assumption search, fresh binders, and rendering

-- The model follows `synthesize`, `fresh`, and `render` in prove.ml over
-- names as lists of character codes. A context lists the names in scope,
-- innermost first; the empty name is not accessible. The goal is abstract:
-- `accepts` stands for `Elab.goal_accepts` and `opens` for whether the goal
-- is a function type that `Elab.goal_enter` can enter. The proofs show that
-- every variable the search chooses is printed with a name that Agda
-- resolves back to the same de Bruijn index, and that `fresh` returns a name
-- outside the context after a bounded number of attempts. They do not cover
-- the elaborator's goal operations, the type check of the candidate, or the
-- output budget.

open import Agda.Builtin.Nat using (Nat; zero; suc; _+_; _==_)
open import Agda.Builtin.Bool using (Bool; true; false)
open import Agda.Builtin.List using (List; []; _∷_)
open import Agda.Builtin.Maybe using (Maybe; just; nothing)
open import Agda.Builtin.Sigma using (Σ; _,_)

Name : Set
Name = List Nat

data ⊥ : Set where

cong : ∀ {A B : Set} (f : A → B) {x y} → x ≡ y → f x ≡ f y
cong f refl = refl

sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl

trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl equal = equal

true≢false : true ≡ false → ⊥
true≢false ()

⊥-elim : ∀ {A : Set} → ⊥ → A
⊥-elim ()

nothing≢just : ∀ {A : Set} {value : A} → nothing ≡ just value → ⊥
nothing≢just ()

_∧_ : Bool → Bool → Bool
true ∧ right = right
false ∧ right = false

_∨_ : Bool → Bool → Bool
true ∨ right = true
false ∨ right = right

not : Bool → Bool
not true = false
not false = true

infixr 5 _++_
_++_ : ∀ {A : Set} → List A → List A → List A
[] ++ right = right
(head ∷ left) ++ right = head ∷ (left ++ right)

length : ∀ {A : Set} → List A → Nat
length [] = zero
length (head ∷ tail) = suc (length tail)

mapMaybe : ∀ {A B : Set} → (A → B) → Maybe A → Maybe B
mapMaybe f nothing = nothing
mapMaybe f (just value) = just (f value)

-- Exact name comparison, as `String.equal`.
same : Name → Name → Bool
same [] [] = true
same [] (b ∷ bs) = false
same (a ∷ as) [] = false
same (a ∷ as) (b ∷ bs) = (a == b) ∧ same as bs

==-sound : ∀ m n → (m == n) ≡ true → m ≡ n
==-sound zero zero equal = refl
==-sound (suc m) (suc n) equal = cong suc (==-sound m n equal)

==-refl : ∀ n → (n == n) ≡ true
==-refl zero = refl
==-refl (suc n) = ==-refl n

same-sound : ∀ m n → same m n ≡ true → m ≡ n
same-sound [] [] equal = refl
same-sound (a ∷ as) (b ∷ bs) equal with a == b in heads
... | true rewrite ==-sound a b heads = cong (b ∷_) (same-sound as bs equal)

same-refl : ∀ n → same n n ≡ true
same-refl [] = refl
same-refl (a ∷ as) rewrite ==-refl a = same-refl as

member : Name → List Name → Bool
member name [] = false
member name (entry ∷ entries) = same name entry ∨ member name entries

empty : Name → Bool
empty [] = true
empty (head ∷ tail) = false

------------------------------------------------------------------------
-- Choosing an assumption

remember : Name → List Name → List Name
remember [] seen = seen
remember (head ∷ tail) seen = (head ∷ tail) ∷ seen

-- `assumption` scans the context from the innermost entry. It accepts an
-- accessible name not shadowed by an inner entry, and remembers each
-- accessible name it passes.
assumption : (Nat → Bool) → Nat → List Name → List Name → Maybe Nat
assumption accepts index seen [] = nothing
assumption accepts index seen (name ∷ rest)
  with not (empty name) ∧ (not (member name seen) ∧ accepts index)
... | true = just index
... | false = assumption accepts (suc index) (remember name seen) rest

-- How Agda reads a printed name: the innermost entry with that name.
resolve : Name → List Name → Maybe Nat
resolve name [] = nothing
resolve name (entry ∷ entries) with same name entry
... | true = just 0
... | false = mapMaybe suc (resolve name entries)

nth : List Name → Nat → Maybe Name
nth [] index = nothing
nth (entry ∷ entries) zero = just entry
nth (entry ∷ entries) (suc index) = nth entries index

-- Every accessible name among the entries passed is remembered.
Covered : List Name → List Name → Set
Covered passed seen = ∀ name → empty name ≡ false →
  member name passed ≡ true → member name seen ≡ true

shift : Nat → Maybe Nat → Maybe Nat
shift zero result = result
shift (suc count) result = mapMaybe suc (shift count result)

∨-left : ∀ left {right} → left ≡ true → (left ∨ right) ≡ true
∨-left true equal = refl

∨-right : ∀ left {right} → right ≡ true → (left ∨ right) ≡ true
∨-right true equal = refl
∨-right false equal = equal

-- An unshadowed name resolves past the entries already passed.
resolve-past : ∀ name passed seen entries →
  empty name ≡ false → member name seen ≡ false → Covered passed seen →
  resolve name (passed ++ entries) ≡ shift (length passed) (resolve name entries)
resolve-past name [] seen entries accessible fresh covered = refl
resolve-past name (entry ∷ passed) seen entries accessible fresh covered
  with same name entry in matched
... | true = ⊥-elim (true≢false (trans (sym
      (covered name accessible (∨-left (same name entry) matched))) fresh))
... | false = cong (mapMaybe suc)
  (resolve-past name passed seen entries accessible fresh
    (λ other accessible′ found →
      covered other accessible′ (∨-right (same other entry) found)))

nth-past : ∀ passed name entries →
  nth (passed ++ (name ∷ entries)) (length passed) ≡ just name
nth-past [] name entries = refl
nth-past (entry ∷ passed) name entries = nth-past passed name entries

shift-zero : ∀ count → shift count (just 0) ≡ just (count + 0)
shift-zero zero = refl
shift-zero (suc count) = cong (mapMaybe suc) (shift-zero count)

+-zero : ∀ n → n + 0 ≡ n
+-zero zero = refl
+-zero (suc n) = cong suc (+-zero n)

++-assoc : ∀ {A : Set} (xs ys zs : List A) →
  (xs ++ ys) ++ zs ≡ xs ++ (ys ++ zs)
++-assoc [] ys zs = refl
++-assoc (x ∷ xs) ys zs = cong (x ∷_) (++-assoc xs ys zs)

length-snoc : ∀ {A : Set} (xs : List A) x →
  length (xs ++ (x ∷ [])) ≡ suc (length xs)
length-snoc [] x = refl
length-snoc (head ∷ xs) x = cong suc (length-snoc xs x)

member-snoc : ∀ name passed entry → member name (passed ++ (entry ∷ [])) ≡ true →
  (member name passed ≡ true → ⊥) → same name entry ≡ true
member-snoc name [] entry found missing with same name entry
... | true = refl
... | false = ⊥-elim (true≢false (sym found))
member-snoc name (head ∷ passed) entry found missing with same name head
... | true = ⊥-elim (missing refl)
... | false = member-snoc name passed entry found missing

-- A variable the search returns is printed under a name that resolves to it.
Scoped : List Name → Nat → Set
Scoped context index =
  Σ Name (λ name → Σ (nth context index ≡ just name) (λ _ →
    Σ (empty name ≡ false) (λ _ → resolve name context ≡ just index)))

subst : ∀ {A : Set} (P : A → Set) {x y} → x ≡ y → P x → P y
subst P refl value = value

remember-keeps : ∀ other name seen → member other seen ≡ true →
  member other (remember name seen) ≡ true
remember-keeps other [] seen found = found
remember-keeps other (head ∷ tail) seen found =
  ∨-right (same other (head ∷ tail)) found

remember-adds : ∀ other name seen → empty name ≡ false →
  same other name ≡ true → member other (remember name seen) ≡ true
remember-adds other (head ∷ tail) seen accessible matched =
  ∨-left (same other (head ∷ tail)) matched

covered-step : ∀ passed seen name → Covered passed seen →
  Covered (passed ++ (name ∷ [])) (remember name seen)
covered-step passed seen name covered other accessible found
  with member other passed in earlier
... | true = remember-keeps other name seen (covered other accessible earlier)
... | false with same other name in matched
...   | true rewrite same-sound other name matched =
  remember-adds name name seen accessible (same-refl name)
...   | false = ⊥-elim (true≢false (trans (sym
        (member-snoc other passed name found (λ present →
          true≢false (trans (sym present) earlier)))) matched))

assumption-scoped : ∀ accepts passed seen entries {index} →
  Covered passed seen →
  assumption accepts (length passed) seen entries ≡ just index →
  Scoped (passed ++ entries) index

assumption-later : ∀ accepts passed seen name rest {index} →
  Covered passed seen →
  assumption accepts (suc (length passed)) (remember name seen) rest ≡
    just index →
  Scoped (passed ++ (name ∷ rest)) index
assumption-later accepts passed seen name rest {index} covered chosen =
  subst (λ context → Scoped context index) (++-assoc passed (name ∷ []) rest)
    (assumption-scoped accepts (passed ++ (name ∷ [])) (remember name seen) rest
      (covered-step passed seen name covered)
      (subst (λ count → assumption accepts count (remember name seen) rest ≡
          just index)
        (sym (length-snoc passed name)) chosen))

assumption-scoped accepts passed seen [] covered ()
assumption-scoped accepts passed seen (name ∷ rest) covered chosen
  with empty name in accessible | member name seen in shadowed
     | accepts (length passed) in accepted
assumption-scoped accepts passed seen (name ∷ rest) covered refl
  | false | false | true =
  name , nth-past passed name rest , accessible ,
  trans (resolve-past name passed seen (name ∷ rest) accessible shadowed covered)
    (trans (cong (shift (length passed)) (resolved name))
      (trans (shift-zero (length passed)) (cong just (+-zero (length passed)))))
  where
  resolved : ∀ name → resolve name (name ∷ rest) ≡ just 0
  resolved name rewrite same-refl name = refl
... | true | _ | _ = assumption-later accepts passed seen name rest covered chosen
... | false | true | _ =
  assumption-later accepts passed seen name rest covered chosen
... | false | false | false =
  assumption-later accepts passed seen name rest covered chosen

------------------------------------------------------------------------
-- Fresh binder names

-- `fresh` tries a base name, then adds a prime until the name is unused.
-- The native loop has no fuel; the model shows that one attempt more than
-- the longest name in scope always suffices.
prime : Nat
prime = 39

attempt : Nat → List Name → Name → Maybe Name
attempt zero names trial = nothing
attempt (suc fuel) names trial with member trial names
... | true = attempt fuel names (trial ++ (prime ∷ []))
... | false = just trial

attempt-fresh : ∀ fuel names trial {name} →
  attempt fuel names trial ≡ just name → member name names ≡ false
attempt-fresh zero names trial ()
attempt-fresh (suc fuel) names trial chosen
  with member trial names in used
... | true = attempt-fresh fuel names (trial ++ (prime ∷ [])) chosen
attempt-fresh (suc fuel) names trial refl | false = used

infix 4 _≤_
data _≤_ : Nat → Nat → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

max : Nat → Nat → Nat
max zero n = n
max (suc m) zero = suc m
max (suc m) (suc n) = suc (max m n)

≤-refl : ∀ n → n ≤ n
≤-refl zero = z≤n
≤-refl (suc n) = s≤s (≤-refl n)

≤-trans : ∀ {l m n} → l ≤ m → m ≤ n → l ≤ n
≤-trans z≤n below = z≤n
≤-trans (s≤s below) (s≤s above) = s≤s (≤-trans below above)

≤-maxˡ : ∀ m n → m ≤ max m n
≤-maxˡ zero n = z≤n
≤-maxˡ (suc m) zero = ≤-refl (suc m)
≤-maxˡ (suc m) (suc n) = s≤s (≤-maxˡ m n)

≤-maxʳ : ∀ m n → n ≤ max m n
≤-maxʳ zero n = ≤-refl n
≤-maxʳ (suc m) zero = z≤n
≤-maxʳ (suc m) (suc n) = s≤s (≤-maxʳ m n)

longest : List Name → Nat
longest [] = zero
longest (name ∷ names) = max (length name) (longest names)

same-length : ∀ m n → same m n ≡ true → length m ≡ length n
same-length m n matched rewrite same-sound m n matched = refl

≡-≤ : ∀ {m n} → m ≡ n → m ≤ n
≡-≤ {m} refl = ≤-refl m

member-length : ∀ name names → member name names ≡ true →
  length name ≤ longest names
member-length name (entry ∷ names) found with same name entry in matched
... | true = ≤-trans (≡-≤ (same-length name entry matched))
  (≤-maxˡ (length entry) (longest names))
... | false = ≤-trans (member-length name names found)
  (≤-maxʳ (length entry) (longest names))

+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n = cong suc (+-suc m n)

≤-irrefl : ∀ {n} → suc n ≤ n → ⊥
≤-irrefl (s≤s below) = ≤-irrefl below

≤-+ʳ : ∀ m n → m ≤ m + n
≤-+ʳ zero n = z≤n
≤-+ʳ (suc m) n = s≤s (≤-+ʳ m n)

-- Enough fuel: once the trial is longer than every name in scope it is
-- unused, and each attempt makes it one prime longer.
attempt-succeeds : ∀ fuel names trial →
  suc (longest names) ≤ length trial + fuel →
  Σ Name (λ name → attempt (suc fuel) names trial ≡ just name)
attempt-succeeds fuel names trial enough
  with member trial names in used
... | false = trial , refl
attempt-succeeds zero names trial enough | true
  = ⊥-elim (≤-irrefl (≤-trans enough
    (≤-trans (≡-≤ (+-zero (length trial)))
      (member-length trial names used))))
attempt-succeeds (suc fuel) names trial enough | true =
  attempt-succeeds fuel names (trial ++ (prime ∷ []))
    (≤-trans enough (≡-≤ (trans (+-suc (length trial) fuel)
      (cong (_+ fuel) (sym (length-snoc trial prime))))))

-- With one attempt more than the longest name in scope, `fresh` returns an
-- unused name.
fresh : List Name → Name → Maybe Name
fresh names base = attempt (suc (suc (longest names))) names base

fresh-defined : ∀ names base → Σ Name (λ name → fresh names base ≡ just name)
fresh-defined names base =
  attempt-succeeds (suc (longest names)) names base
    (≤-trans (≤-+ʳ (suc (longest names)) (length base))
      (≡-≤ (+-comm (suc (longest names)) (length base))))
  where
  +-comm : ∀ m n → m + n ≡ n + m
  +-comm zero n = sym (+-zero n)
  +-comm (suc m) n = trans (cong suc (+-comm m n)) (sym (+-suc n m))

fresh-unused : ∀ names base {name} → fresh names base ≡ just name →
  member name names ≡ false
fresh-unused names base = attempt-fresh (suc (suc (longest names))) names base

------------------------------------------------------------------------
-- Rendering synthesized terms

data Term : Set where
  var : Nat → Term
  lam : Name → Term → Term

data Printed : Set where
  named : Name → Printed
  binder : Name → Printed → Printed

-- `render`: a variable prints as its accessible name; a lambda prints its
-- binder and extends the names for its body.
render : List Name → Term → Maybe Printed
render context (var index) with nth context index
... | nothing = nothing
... | just name with empty name
...   | true = nothing
...   | false = just (named name)
render context (lam name body) = mapMaybe (binder name) (render (name ∷ context) body)

-- How Agda scopes the printed term.
read : List Name → Printed → Maybe Term
read context (named name) = mapMaybe var (resolve name context)
read context (binder name body) = mapMaybe (lam name) (read (name ∷ context) body)

-- Every variable is printed with a name that resolves to it.
WellScoped : List Name → Term → Set
WellScoped context (var index) = Scoped context index
WellScoped context (lam name body) = WellScoped (name ∷ context) body

render-read : ∀ context term → WellScoped context term →
  Σ Printed (λ printed → Σ (render context term ≡ just printed) (λ _ →
    read context printed ≡ just term))
render-read context (var index) (name , found , accessible , resolved)
  rewrite found | accessible =
  named name , refl , cong (mapMaybe var) resolved
render-read context (lam name body) scoped
  with render-read (name ∷ context) body scoped
... | printed , rendered , readable =
  binder name printed , cong (mapMaybe (binder name)) rendered ,
  cong (mapMaybe (lam name)) readable

-- `synthesize` with explicit fuel standing for the search budget: try an
-- assumption, otherwise enter a function goal under a fresh binder.
synthesize : (accepts : List Name → Nat → Bool) (opens : List Name → Bool) →
  Nat → List Name → Maybe Term
synthesize accepts opens zero context = nothing
synthesize accepts opens (suc fuel) context
  with assumption (accepts context) 0 [] context
... | just index = just (var index)
... | nothing with opens context | fresh context (120 ∷ [])
...   | false | _ = nothing
...   | true | nothing = nothing
...   | true | just name =
  mapMaybe (lam name) (synthesize accepts opens fuel (name ∷ context))

nothing-passed : Covered [] []
nothing-passed name accessible ()

synthesize-scoped : ∀ accepts opens fuel context {term} →
  synthesize accepts opens fuel context ≡ just term → WellScoped context term
synthesize-scoped accepts opens zero context ()
synthesize-scoped accepts opens (suc fuel) context found
  with assumption (accepts context) 0 [] context in chosen
synthesize-scoped accepts opens (suc fuel) context refl | just index =
  assumption-scoped (accepts context) [] [] context nothing-passed chosen
... | nothing with opens context | fresh context (120 ∷ [])
...   | false | _ = ⊥-elim (nothing≢just found)
...   | true | nothing = ⊥-elim (nothing≢just found)
...   | true | just name
  with synthesize accepts opens fuel (name ∷ context) in inner
synthesize-scoped accepts opens (suc fuel) context refl
  | nothing | true | just name | just body =
  synthesize-scoped accepts opens fuel (name ∷ context) inner
...   | nothing = ⊥-elim (nothing≢just found)

-- So every term the search finds prints as text that reads back as itself.
synthesize-renders : ∀ accepts opens fuel context {term} →
  synthesize accepts opens fuel context ≡ just term →
  Σ Printed (λ printed → Σ (render context term ≡ just printed) (λ _ →
    read context printed ≡ just term))
synthesize-renders accepts opens fuel context {term} found =
  render-read context term (synthesize-scoped accepts opens fuel context found)

-- A binder that shadows an outer name hides it from the search: under
-- x, x the outer x is not offered, while a fresh name would not shadow it.
_ : assumption (λ index → index == 1) 0 []
      ((120 ∷ []) ∷ (120 ∷ []) ∷ []) ≡ nothing
_ = refl

_ : fresh ((120 ∷ []) ∷ (120 ∷ 39 ∷ []) ∷ []) (120 ∷ [])
      ≡ just (120 ∷ 39 ∷ 39 ∷ [])
_ = refl
