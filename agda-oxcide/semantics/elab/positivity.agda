{-# OPTIONS --safe --without-K #-}

module positivity where

open import Agda.Builtin.Equality using (_≡_; refl)

-- How a datatype occurs in the type of a constructor field: not at all (∅),
-- only strictly positively (⊕), or in some other way (⊖). A definition is
-- accepted when every field is ∅ or ⊕.
data Occurrence : Set where
  ∅ ⊕ ⊖ : Occurrence

-- Occurrences in two parts of a type combine to the worse one.
infixl 6 _∨_

_∨_ : Occurrence → Occurrence → Occurrence
∅ ∨ o = o
⊕ ∨ ∅ = ⊕
⊕ ∨ ⊕ = ⊕
⊕ ∨ ⊖ = ⊖
⊖ ∨ o = ⊖

-- Under an argument position: a strictly positive position keeps the
-- occurrence, any other position turns it into ⊖.
infixl 7 _∙_

_∙_ : (position inner : Occurrence) → Occurrence
p ∙ ∅ = ∅
∅ ∙ ⊕ = ⊖
∅ ∙ ⊖ = ⊖
⊕ ∙ ⊕ = ⊕
⊕ ∙ ⊖ = ⊖
⊖ ∙ ⊕ = ⊖
⊖ ∙ ⊖ = ⊖

∨-identityˡ : ∀ o → ∅ ∨ o ≡ o
∨-identityˡ o = refl

∨-identityʳ : ∀ o → o ∨ ∅ ≡ o
∨-identityʳ ∅ = refl
∨-identityʳ ⊕ = refl
∨-identityʳ ⊖ = refl

∨-idem : ∀ o → o ∨ o ≡ o
∨-idem ∅ = refl
∨-idem ⊕ = refl
∨-idem ⊖ = refl

∨-comm : ∀ a b → a ∨ b ≡ b ∨ a
∨-comm ∅ ∅ = refl
∨-comm ∅ ⊕ = refl
∨-comm ∅ ⊖ = refl
∨-comm ⊕ ∅ = refl
∨-comm ⊕ ⊕ = refl
∨-comm ⊕ ⊖ = refl
∨-comm ⊖ ∅ = refl
∨-comm ⊖ ⊕ = refl
∨-comm ⊖ ⊖ = refl

∨-assoc : ∀ a b c → (a ∨ b) ∨ c ≡ a ∨ (b ∨ c)
∨-assoc ∅ b c = refl
∨-assoc ⊕ ∅ c = refl
∨-assoc ⊕ ⊕ ∅ = refl
∨-assoc ⊕ ⊕ ⊕ = refl
∨-assoc ⊕ ⊕ ⊖ = refl
∨-assoc ⊕ ⊖ c = refl
∨-assoc ⊖ b c = refl

-- One bad occurrence anywhere rejects the whole field.
⊖-absorbs : ∀ o → o ∨ ⊖ ≡ ⊖
⊖-absorbs ∅ = refl
⊖-absorbs ⊕ = refl
⊖-absorbs ⊖ = refl

-- An absent datatype stays absent under any position.
∙-absent : ∀ p → p ∙ ∅ ≡ ∅
∙-absent p = refl

-- Nesting inside a strictly positive parameter, such as List D, is harmless.
∙-positive : ∀ o → ⊕ ∙ o ≡ o
∙-positive ∅ = refl
∙-positive ⊕ = refl
∙-positive ⊖ = refl

-- Under any other position an occurrence is bad: (D → A) → D is rejected.
∙-negative : ∀ p → ⊖ ∙ ⊕ ≡ ⊖ ∨ p ∙ ∅
∙-negative p = refl

-- To the left of an arrow every occurrence is bad.
left-of-arrow : Occurrence → Occurrence
left-of-arrow o = ⊖ ∙ o

left-of-arrow-bad : ∀ o → left-of-arrow o ∨ o ≡ left-of-arrow o ∨ ⊖ ∙ o
left-of-arrow-bad ∅ = refl
left-of-arrow-bad ⊕ = refl
left-of-arrow-bad ⊖ = refl

-- A position that is not strictly positive never yields ⊕.
data ⊥ : Set where

never-positive : ∀ o → ⊖ ∙ o ≡ ⊕ → ⊥
never-positive ∅ ()
never-positive ⊕ ()
never-positive ⊖ ()

-- That strict positivity makes datatypes well-founded is the standard
-- metatheory of inductive types and is assumed, not proved here.

------------------------------------------------------------------------
-- Mutual definitions: a bad occurrence on a cycle

-- In a mutual block, a definition can occur in itself through the others.
-- `check` in `positivity.ml` looks, for each definition in turn, only at
-- occurrences of that definition and of definitions not yet marked as
-- defined. Once D is defined, an occurrence of D in E is invisible while E
-- is checked, so `D = d : E → D`, `E = e : (D → ⊥) → E` is accepted at this
-- commit, though E occurs in itself to the left of an arrow through D.
--
-- The model is an occurrence graph: an edge a → b labelled o says that b
-- occurs in a field of a with occurrence o (⊕ or ⊖, never ∅). A walk from
-- a to c composes its labels with `_∙_`, so its label is how c occurs in a
-- through the walk. It proves that a definition occurs in itself badly
-- (a closed walk labelled ⊖) exactly when some ⊖ edge lies on a cycle,
-- so a checker may decide positivity per strongly connected component:
-- reject exactly the ⊖ edges whose target reaches their source. It also
-- shows that a block with no ⊖ edge among its members has no bad cycle, and
-- that the order-dependent check above misses the example. The model omits
-- parameters (`info.positive`), indices, records, and how edges are read
-- off constructor types; it is not a proof about `positivity.ml`.

data _⊎_ (A B : Set) : Set where
  left : A → A ⊎ B
  right : B → A ⊎ B

record Σ (A : Set) (B : A → Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B fst

infixr 4 _,_
infixr 2 _×_

_×_ : Set → Set → Set
A × B = Σ A (λ _ → B)

data Present : Occurrence → Set where
  ⊕ : Present ⊕
  ⊖ : Present ⊖

module Mutual
  (Node : Set)
  (Edge : Node → Node → Occurrence → Set)
  (present : ∀ {a b o} → Edge a b o → Present o) where

  data Walk : Node → Node → Occurrence → Set where
    edge : ∀ {a b o} → Edge a b o → Walk a b o
    step : ∀ {a b c p q} → Edge a b p → Walk b c q → Walk a c (p ∙ q)

  -- Reachability, ignoring labels, including the empty walk.
  data Reach : Node → Node → Set where
    here : ∀ {a} → Reach a a
    there : ∀ {a b c o} → Edge a b o → Reach b c → Reach a c

  reach-++ : ∀ {a b c} → Reach a b → Reach b c → Reach a c
  reach-++ here r = r
  reach-++ (there e r) s = there e (reach-++ r s)

  walk-reach : ∀ {a c o} → Walk a c o → Reach a c
  walk-reach (edge e) = there e here
  walk-reach (step e w) = there e (walk-reach w)

  walk-present : ∀ {a c o} → Walk a c o → Present o
  walk-present (edge e) = present e
  walk-present (step e w) with present e | walk-present w
  ... | ⊕ | ⊕ = ⊕
  ... | ⊕ | ⊖ = ⊖
  ... | ⊖ | ⊕ = ⊖
  ... | ⊖ | ⊖ = ⊖

  record BadEdge (a c : Node) : Set where
    constructor bad
    field
      {from to} : Node
      before : Reach a from
      negative : Edge from to ⊖
      after : Reach to c

  -- A walk labelled ⊖ passes through a ⊖ edge.
  walk-bad : ∀ {a c o} → Walk a c o → o ≡ ⊖ → BadEdge a c
  walk-bad (edge e) refl = bad here e here
  walk-bad (step e w) label with present e | walk-present w
  ... | ⊖ | _ = bad here e (walk-reach w)
  ... | ⊕ | ⊖ with walk-bad w refl
  ...   | bad before negative after = bad (there e before) negative after
  walk-bad (step e w) () | ⊕ | ⊕

  -- A ⊖ edge followed by a way back is a closed walk labelled ⊖.
  reach-walk : ∀ {a c} → Reach a c → (a ≡ c) ⊎ Σ Occurrence (λ o → Walk a c o)
  reach-walk here = left refl
  reach-walk (there {o = o} e r) with reach-walk r
  ... | left refl = right (o , edge e)
  ... | right (q , w) = right (_ , step e w)

  ⊖-∙ : ∀ {o} → Present o → ⊖ ∙ o ≡ ⊖
  ⊖-∙ ⊕ = refl
  ⊖-∙ ⊖ = refl

  relabel : ∀ {a c o o′} → Walk a c o → o ≡ o′ → Walk a c o′
  relabel w refl = w

  cycle-walk : ∀ {x y} → Edge x y ⊖ → Reach y x → Walk x x ⊖
  cycle-walk e r with reach-walk r
  ... | left refl = edge e
  ... | right (q , w) = relabel (step e w) (⊖-∙ (walk-present w))

  -- A definition occurs badly in itself exactly when a ⊖ edge lies on a
  -- cycle.
  bad-cycle : ∀ {a} → Walk a a ⊖ → Σ Node (λ x → Σ Node (λ y → Edge x y ⊖ × Reach y x))
  bad-cycle w with walk-bad w refl
  ... | bad {from} {to} before negative after = from , to , negative , reach-++ after before

  cycle-bad : ∀ {x y} → Edge x y ⊖ → Reach y x → Σ Node (λ a → Walk a a ⊖)
  cycle-bad {x} e r = x , cycle-walk e r

  -- A block with no ⊖ edge has no bad cycle.
  all-positive : (∀ {a b} → Edge a b ⊖ → ⊥) → ∀ {a} → Walk a a ⊖ → ⊥
  all-positive none w with bad-cycle w
  ... | _ , _ , negative , _ = none negative

-- The order-dependent check misses the bad cycle of the example.
module Example where
  open import Agda.Builtin.Bool using (Bool; true; false)
  open import Agda.Builtin.List using (List; []; _∷_)

  data Name : Set where
    D E : Name

  -- `d : E → D` and `e : (D → ⊥) → E`.
  data Edge : Name → Name → Occurrence → Set where
    d-field : Edge D E ⊕
    e-field : Edge E D ⊖

  present : ∀ {a b o} → Edge a b o → Present o
  present d-field = ⊕
  present e-field = ⊖

  open Mutual Name Edge present

  e-in-e : Walk E E ⊖
  e-in-e = step e-field (edge d-field)

  -- The checker's view: the occurrences in a definition's fields.
  fields : Name → List (Σ Name (λ _ → Occurrence))
  fields D = (E , ⊕) ∷ []
  fields E = (D , ⊖) ∷ []

  same : Name → Name → Bool
  same D D = true
  same E E = true
  same _ _ = false

  member : Name → List Name → Bool
  member a [] = false
  member a (b ∷ bs) with same a b
  ... | true = true
  ... | false = member a bs

  -- An occurrence is examined when it names the definition being checked
  -- or one not yet defined; `⊖` among the examined ones rejects.
  examined-bad : Name → List Name → List (Σ Name (λ _ → Occurrence)) → Bool
  examined-bad self defined [] = false
  examined-bad self defined ((b , ⊖) ∷ rest) with same b self | member b defined
  ... | true | _ = true
  ... | false | false = true
  ... | false | true = examined-bad self defined rest
  examined-bad self defined ((b , _) ∷ rest) = examined-bad self defined rest

  -- Check the definitions in order, marking each defined after its check.
  in-order : List Name → List Name → Bool
  in-order defined [] = true
  in-order defined (a ∷ rest) with examined-bad a defined (fields a)
  ... | true = false
  ... | false = in-order (a ∷ defined) rest

  -- Checking D first accepts the block, although E occurs badly in E.
  missed : in-order [] (D ∷ E ∷ []) ≡ true
  missed = refl

  -- Checking E first rejects it: the verdict depends on the order.
  caught : in-order [] (E ∷ D ∷ []) ≡ false
  caught = refl

------------------------------------------------------------------------
-- Deciding the cycle rule by bounded reachability

-- `Mutual` characterizes a bad block: some ⊖ edge whose target reaches its
-- source. This section gives a procedure that decides it on a finite block
-- and proves the procedure correct against that characterization.
--
-- A block is a list of arcs (a , b , o) over nodes with decidable equality,
-- every node listed in `nodes`. Arcs labelled ∅ are not edges. `reach? k`
-- asks whether b can be reached from a in at most k edges, and `rejects`
-- asks, for each ⊖ arc a → b, whether `reach? (length nodes) b a` holds.
-- `rejects-sound` and `rejects-complete` prove that `rejects` is true exactly
-- when some definition occurs in itself through a walk labelled ⊖. The
-- bound `length nodes` suffices because a walk with a repeated node can be
-- shortened (`shorten`) and a walk without one has at most `length nodes`
-- edges (`unique-bound`).
--
-- This is a specification of a decision procedure on the model, not of
-- `positivity.ml`, whose order-dependent check is shown incomplete above.
-- A strongly connected component computation decides the same property
-- faster; the bounded search here is the reference it must agree with.
module Decide where
  open import Agda.Builtin.Bool using (Bool; true; false)
  open import Agda.Builtin.List using (List; []; _∷_)
  open import Agda.Builtin.Nat using (Nat; zero; suc)

  ⊥-elim : {A : Set} → ⊥ → A
  ⊥-elim ()

  cong-suc : ∀ {m n} → m ≡ n → suc m ≡ suc n
  cong-suc refl = refl

  data Dec (A : Set) : Set where
    yes : A → Dec A
    no : (A → ⊥) → Dec A

  does : {A : Set} → Dec A → Bool
  does (yes _) = true
  does (no _) = false

  does-sound : {A : Set} (d : Dec A) → does d ≡ true → A
  does-sound (yes a) _ = a
  does-sound (no _) ()

  does-yes : {A : Set} (d : Dec A) → A → does d ≡ true
  does-yes (yes _) _ = refl
  does-yes (no n) a = ⊥-elim (n a)

  infix 4 _∈_ _≤_

  data _∈_ {A : Set} (x : A) : List A → Set where
    here : ∀ {xs} → x ∈ (x ∷ xs)
    there : ∀ {y xs} → x ∈ xs → x ∈ (y ∷ xs)

  data _≤_ : Nat → Nat → Set where
    z≤n : ∀ {n} → zero ≤ n
    s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n

  ≤-cast : ∀ {m n n′} → m ≤ n → n ≡ n′ → m ≤ n′
  ≤-cast le refl = le

  length : {A : Set} → List A → Nat
  length [] = zero
  length (_ ∷ xs) = suc (length xs)

  infixr 6 _&&_
  infixr 5 _||_

  _&&_ : Bool → Bool → Bool
  true && b = b
  false && _ = false

  _||_ : Bool → Bool → Bool
  true || _ = true
  false || b = b

  &&-left : ∀ {a b} → a && b ≡ true → a ≡ true
  &&-left {true} _ = refl
  &&-left {false} ()

  &&-right : ∀ {a b} → a && b ≡ true → b ≡ true
  &&-right {true} p = p
  &&-right {false} ()

  &&-intro : ∀ {a b} → a ≡ true → b ≡ true → a && b ≡ true
  &&-intro refl refl = refl

  ||-cases : ∀ {a b} → a || b ≡ true → (a ≡ true) ⊎ (b ≡ true)
  ||-cases {true} _ = left refl
  ||-cases {false} p = right p

  ||-left : ∀ {a} b → a ≡ true → a || b ≡ true
  ||-left _ refl = refl

  ||-right : ∀ a {b} → b ≡ true → a || b ≡ true
  ||-right true _ = refl
  ||-right false p = p

  any : {A : Set} → (A → Bool) → List A → Bool
  any f [] = false
  any f (x ∷ xs) = f x || any f xs

  any-true : {A : Set} (f : A → Bool) (xs : List A) → any f xs ≡ true →
    Σ A (λ x → x ∈ xs × f x ≡ true)
  any-true f [] ()
  any-true f (x ∷ xs) p with ||-cases {f x} p
  ... | left q = x , here , q
  ... | right q with any-true f xs q
  ...   | y , m , r = y , there m , r

  any-intro : {A : Set} (f : A → Bool) {x : A} {xs : List A} → x ∈ xs →
    f x ≡ true → any f xs ≡ true
  any-intro f here p = ||-left _ p
  any-intro f (there {y} m) p = ||-right (f y) (any-intro f m p)

  live : Occurrence → Bool
  live ∅ = false
  live ⊕ = true
  live ⊖ = true

  live-present : ∀ o → live o ≡ true → Present o
  live-present ∅ ()
  live-present ⊕ _ = ⊕
  live-present ⊖ _ = ⊖

  present-live : ∀ {o} → Present o → live o ≡ true
  present-live ⊕ = refl
  present-live ⊖ = refl

  negative : Occurrence → Bool
  negative ∅ = false
  negative ⊕ = false
  negative ⊖ = true

  negative-⊖ : ∀ o → negative o ≡ true → o ≡ ⊖
  negative-⊖ ∅ ()
  negative-⊖ ⊕ ()
  negative-⊖ ⊖ _ = refl

  module Graph
    (Node : Set)
    (_≟_ : (a b : Node) → Dec (a ≡ b))
    (nodes : List Node)
    (listed : ∀ a → a ∈ nodes)
    (arcs : List (Node × Node × Occurrence)) where

    -- An edge is a listed arc whose label is present.
    Edge : Node → Node → Occurrence → Set
    Edge a b o = Present o × ((a , b , o) ∈ arcs)

    edge-present : ∀ {a b o} → Edge a b o → Present o
    edge-present (p , _) = p

    open Mutual Node Edge edge-present

    _==_ : Node → Node → Bool
    a == b = does (a ≟ b)

    ==-sound : ∀ a b → a == b ≡ true → a ≡ b
    ==-sound a b p = does-sound (a ≟ b) p

    ==-refl : ∀ a → a == a ≡ true
    ==-refl a = does-yes (a ≟ a) refl

    -- Following one arc out of a, then asking `next` about its target.
    follows : (Node → Bool) → Node → Node × Node × Occurrence → Bool
    follows next a (x , y , o) = (x == a) && live o && next y

    reach? : Nat → Node → Node → Bool
    reach? zero a b = a == b
    reach? (suc k) a b = (a == b) || any (follows (λ y → reach? k y b) a) arcs

    reach-≡ : ∀ {a b} → a ≡ b → Reach a b
    reach-≡ refl = here

    edge-≡ : ∀ {x a y o} → x ≡ a → Present o → (x , y , o) ∈ arcs → Edge a y o
    edge-≡ refl p m = p , m

    reach?-sound : ∀ k a b → reach? k a b ≡ true → Reach a b
    reach?-sound zero a b p = reach-≡ (==-sound a b p)
    reach?-sound (suc k) a b p with ||-cases {a == b} p
    ... | left q = reach-≡ (==-sound a b q)
    ... | right q with any-true (follows (λ y → reach? k y b) a) arcs q
    ...   | (x , y , o) , m , ok =
      there
        (edge-≡ (==-sound x a (&&-left ok))
          (live-present o (&&-left (&&-right {x == a} ok))) m)
        (reach?-sound k y b (&&-right {live o} (&&-right {x == a} ok)))

    -- Walks of at most k edges.
    data ReachIn : Nat → Node → Node → Set where
      stop : ∀ {k a} → ReachIn k a a
      go : ∀ {k a b c o} → Edge a b o → ReachIn k b c → ReachIn (suc k) a c

    reach?-complete : ∀ {k a b} → ReachIn k a b → reach? k a b ≡ true
    reach?-complete {zero} {a} stop = ==-refl a
    reach?-complete {suc k} {a} stop = ||-left _ (==-refl a)
    reach?-complete {suc k} {a} {c} (go (p , m) r) =
      ||-right (a == c)
        (any-intro (follows (λ y → reach? k y c) a) m
          (&&-intro (==-refl a) (&&-intro (present-live p) (reach?-complete r))))

    widen : ∀ {k m a b} → ReachIn k a b → k ≤ m → ReachIn m a b
    widen stop _ = stop
    widen (go e r) (s≤s le) = go e (widen r le)

    -- The nodes a walk leaves, in order.
    visits : ∀ {a b} → Reach a b → List Node
    visits here = []
    visits (there {a} _ r) = a ∷ visits r

    reach-in : ∀ {a b} (r : Reach a b) → ReachIn (length (visits r)) a b
    reach-in here = stop
    reach-in (there e r) = go e (reach-in r)

    data Unique : List Node → Set where
      none : Unique []
      fresh : ∀ {x xs} → (x ∈ xs → ⊥) → Unique xs → Unique (x ∷ xs)

    record Simple (a b : Node) : Set where
      constructor simple
      field
        walk : Reach a b
        unique : Unique (visits walk)

    -- The rest of a simple walk from a node it leaves is simple.
    from : ∀ {x a b} (r : Reach a b) → Unique (visits r) → x ∈ visits r → Simple x b
    from here none ()
    from (there e r) u here = simple (there e r) u
    from (there e r) (fresh _ u) (there m) = from r u m

    in-head : ∀ {x y : Node} {ys} → x ≡ y → x ∈ (y ∷ ys)
    in-head refl = here

    not-in-[] : ∀ {x : Node} → x ∈ [] → ⊥
    not-in-[] ()

    not-in : ∀ {x y : Node} {ys} → (x ≡ y → ⊥) → (x ∈ ys → ⊥) → x ∈ (y ∷ ys) → ⊥
    not-in x≠y _ here = x≠y refl
    not-in _ x∉ys (there m) = x∉ys m

    _∈?_ : (x : Node) (ys : List Node) → Dec (x ∈ ys)
    x ∈? [] = no not-in-[]
    x ∈? (y ∷ ys) with x ≟ y
    ... | yes x≡y = yes (in-head x≡y)
    ... | no x≠y with x ∈? ys
    ...   | yes m = yes (there m)
    ...   | no x∉ys = no (not-in x≠y x∉ys)

    -- Cut every loop out of a walk.
    shorten : ∀ {a b} → Reach a b → Simple a b
    shorten here = simple here none
    shorten (there {a} e r) with shorten r
    ... | simple s u with a ∈? visits s
    ...   | yes m = from s u m
    ...   | no a∉s = simple (there e s) (fresh a∉s u)

    remove : ∀ {x : Node} {ys} → x ∈ ys → List Node
    remove (here {xs}) = xs
    remove (there {y} m) = y ∷ remove m

    remove-length : ∀ {x : Node} {ys} (m : x ∈ ys) → length ys ≡ suc (length (remove m))
    remove-length here = refl
    remove-length (there m) = cong-suc (remove-length m)

    keep : ∀ {x y : Node} {ys} (m : x ∈ ys) → y ∈ ys → (y ≡ x → ⊥) → y ∈ remove m
    keep here here y≠x = ⊥-elim (y≠x refl)
    keep here (there n) _ = n
    keep (there m) here _ = here
    keep (there m) (there n) y≠x = there (keep m n y≠x)

    ≡-in : ∀ {z x : Node} {xs} → z ≡ x → z ∈ xs → x ∈ xs
    ≡-in refl n = n

    -- A list without repeats, drawn from ys, is no longer than ys.
    unique-bound : ∀ {xs ys : List Node} → Unique xs → (∀ z → z ∈ xs → z ∈ ys) →
      length xs ≤ length ys
    unique-bound none _ = z≤n
    unique-bound {x ∷ xs} {ys} (fresh x∉xs u) sub =
      ≤-cast
        (s≤s (unique-bound u (λ z n →
          keep (sub x here) (sub z (there n)) (λ z≡x → x∉xs (≡-in z≡x n)))))
        (remove-length (sub x here) ⁻¹)
      where
        _⁻¹ : ∀ {m n : Nat} → m ≡ n → n ≡ m
        refl ⁻¹ = refl

    -- Every reachable node is reached within `length nodes` edges.
    complete : ∀ {a b} → Reach a b → reach? (length nodes) a b ≡ true
    complete r with shorten r
    ... | simple s u =
      reach?-complete (widen (reach-in s) (unique-bound u (λ z _ → listed z)))

    -- The cycle rule: reject when the target of some ⊖ arc reaches its
    -- source.
    cyclic : Node × Node × Occurrence → Bool
    cyclic (x , y , o) = negative o && reach? (length nodes) y x

    rejects : Bool
    rejects = any cyclic arcs

    negative-edge : ∀ {x y o} → o ≡ ⊖ → (x , y , o) ∈ arcs → Edge x y ⊖
    negative-edge refl m = ⊖ , m

    rejects-sound : rejects ≡ true → Σ Node (λ a → Walk a a ⊖)
    rejects-sound p with any-true cyclic arcs p
    ... | (x , y , o) , m , ok =
      cycle-bad (negative-edge (negative-⊖ o (&&-left ok)) m)
        (reach?-sound (length nodes) y x (&&-right {negative o} ok))

    rejects-complete : ∀ {a} → Walk a a ⊖ → rejects ≡ true
    rejects-complete w with bad-cycle w
    ... | x , y , (_ , m) , r = any-intro cyclic m (complete r)

    clash : ∀ {b} → b ≡ true → b ≡ false → ⊥
    clash refl ()

    -- An accepted block has no definition that occurs badly in itself.
    accepts-sound : rejects ≡ false → ∀ {a} → Walk a a ⊖ → ⊥
    accepts-sound p w = clash (rejects-complete w) p

  -- The block of `Example` is rejected; a block whose ⊖ arc leaves the
  -- cycle is accepted.
  module Examples where
    open Example using (Name; D; E)

    _≟_ : (a b : Name) → Dec (a ≡ b)
    D ≟ D = yes refl
    E ≟ E = yes refl
    D ≟ E = no (λ ())
    E ≟ D = no (λ ())

    names : List Name
    names = D ∷ E ∷ []

    listed : ∀ a → a ∈ names
    listed D = here
    listed E = there here

    -- `d : E → D` and `e : (D → ⊥) → E`.
    mutual-block : List (Name × Name × Occurrence)
    mutual-block = (D , E , ⊕) ∷ (E , D , ⊖) ∷ []

    mutual-rejected : Graph.rejects Name _≟_ names listed mutual-block ≡ true
    mutual-rejected = refl

    -- `d : D → D` and `e : (D → ⊥) → E`: E does not occur in D.
    outside-block : List (Name × Name × Occurrence)
    outside-block = (D , D , ⊕) ∷ (E , D , ⊖) ∷ []

    outside-accepted : Graph.rejects Name _≟_ names listed outside-block ≡ false
    outside-accepted = refl
