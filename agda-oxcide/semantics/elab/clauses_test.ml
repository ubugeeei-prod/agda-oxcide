let describe = Test.describe

open Source_cases

let () =
  describe "clauses" @@ fun it ->
  it "should match on an erased argument only where Agda allows it" (fun () ->
      let options = "{-# OPTIONS --erasure #-}\n" in
      let vec =
        {|
data Vec (A : Set) : ℕ → Set where
  []  : Vec A 0
  _∷_ : ∀ {n} → A → Vec A n → Vec A (suc n)
|}
      in
      accepts ~options
        (vec
       ^ {|
foo : (n : ℕ) (@0 xs : Vec ℕ n) → ℕ
foo zero    []       = 0
foo (suc n) (x ∷ xs) = foo n xs

data W : Set where
  w : ℕ → W

ignore : @0 W → ℕ
ignore (w n) = 0
|}
        );
      rejects ~options "f : @0 Bool → Bool\nf true = true\nf false = false\n"
        "[SplitError.ErasedDatatype.SeveralConstructors]";
      rejects ~options
        "data W : Set where\n  w : ℕ → W\n\nf : @0 W → ℕ\nf (w n) = n\n"
        "[VariableIsErased]";
      rejects ~options
        "data W : Set where\n  w : ℕ → W\n\ng : ℕ → @0 W → ℕ\ng k (w n) = n\n"
        "[VariableIsErased]";
      let without_k = "{-# OPTIONS --erasure --without-K #-}\n" in
      rejects ~options:without_k
        "t : {A : Set} (P : A → Set) {x y : A} → @0 x ≡ y → P x → P y\n\
         t P refl p = p\n"
        "[SplitError.ErasedDatatype.NoK]";
      rejects ~options:without_k
        "data U : Set where\n  u : U\n\ng : @0 U → U\ng u = u\n"
        "[SplitError.ErasedDatatype.NoErasedMatches]";
      accepts
        ~options:"{-# OPTIONS --erasure --without-K --erased-matches #-}\n"
        "data U : Set where\n  u : U\n\ng : @0 U → U\ng u = u\n";
      rejects ~options "f : @0 ℕ → ℕ\nf 0 = 0\nf _ = 1\n"
        "[SplitError.ErasedDatatype.SeveralConstructors]";
      rejects ~options
        "open import Agda.Builtin.String\n\n\
         f : @0 String → ℕ\n\
         f \"a\" = 0\n\
         f _ = 1\n"
        "a match on an erased argument");
  it "should ensure that every case needs a clause" (fun () ->
      accepts
        "f : Bool → Bool → ℕ\n\
         f true true = 0\n\
         f true false = 1\n\
         f false _ = 2\n";
      rejects "f : Bool → Bool\nf true = false\n" "incomplete pattern matching";
      rejects "f : ℕ → ℕ → ℕ\nf zero zero = 0\nf (suc n) m = 1\n"
        "incomplete pattern matching";
      rejects "f : Bool → ℕ\n" "missing definition");
  it "should retain outer names when introducing an inner clause binding"
    (fun () ->
      accepts
        {|
choose : ℕ → ℕ → ℕ
choose left right = inner right
  where
  inner : ℕ → ℕ
  inner ignored = left

chosen : choose 12 34 ≡ 12
chosen = refl
|});
  it "should carry sequential using bindings into the body and with clauses"
    (fun () ->
      let pair =
        {|
record Pair : Set where
  constructor _,_
  field fst : ℕ
        snd : ℕ
|}
      in
      accepts
        (pair
       ^ {|
sum : ℕ → ℕ
sum n using x , y ← n , 2 | z ← x + y = z + x

sum-law : sum 3 ≡ 8
sum-law = refl

choose : Pair → Bool → ℕ
choose p flag using x , y ← p with flag
... | true = x
... | false = y

choose-law : choose (2 , 3) false ≡ 3
choose-law = refl
|}
        );
      rejects
        (pair ^ "bad : Pair → ℕ\nbad p using x , x ← p = x\n")
        "repeated pattern variable";
      rejects "bad : ℕ → ℕ\nbad n using suc n ← n = n\n"
        "a pattern binder needs the constructor of a record with eta");
  it "should allow a repeated name when the indices force one variable"
    (fun () ->
      accepts
        {|
data At : ℕ → Set where
  at : (k : ℕ) → At k

value : ∀ {k} → At k → At k → ℕ
value (at k) (at k) = k

law : value (at 3) (at 3) ≡ 3
law = refl
|};
      rejects "bad : ℕ → ℕ → ℕ\nbad k k = k\n" "repeated pattern variable");
  it "should ensure that a case with an empty argument needs no clause"
    (fun () ->
      accepts
        {|
data Fin : ℕ → Set where
  fzero : ∀ {n} → Fin (suc n)
  fsuc : ∀ {n} → Fin n → Fin (suc n)
data Vec (A : Set) : ℕ → Set where
  [] : Vec A zero
  _∷ᵛ_ : ∀ {n} → A → Vec A n → Vec A (suc n)
lookup : ∀ {A n} → Vec A n → Fin n → A
lookup (x ∷ᵛ xs) fzero = x
lookup (x ∷ᵛ xs) (fsuc i) = lookup xs i
explode : {A : Set} → ⊥ → A
explode ()
no-fin : Fin zero → ℕ
no-fin ()
|};
      rejects "f : ℕ → ⊥\nf ()\n" "not absurd");
  let fin =
    {|
data Fin : ℕ → Set where
  fzero : {n : ℕ} → Fin (suc n)
  fsuc : {n : ℕ} → Fin n → Fin (suc n)

rank : {n : ℕ} → Fin n → ℕ
rank fzero = 0
rank (fsuc i) = suc (rank i)
|}
  in
  it "should split a later argument that determines an earlier index" (fun () ->
      let source =
        fin
        ^ {|
shape : ℕ → ℕ
shape zero = 0
shape (suc n) = 1

data Tagged : ℕ → Set where
  empty : Tagged 0
  tag : ℕ → Tagged 1

read : ∀ {n} → Tagged (shape n) → Fin n → ℕ
read (tag payload) fzero = payload
|}
      in
      accepts
        (source
       ^ {|
read (tag payload) (fsuc i) = suc payload

first : read {n = 1} (tag 7) fzero ≡ 7
first = refl

next : read {n = 2} (tag 7) (fsuc fzero) ≡ 8
next = refl
|}
        );
      rejects source "incomplete pattern matching");
  it
    "should refine coverage using a constructor pattern from a discarded clause"
    (fun () ->
      accepts
        (fin
       ^ {|
f : (n : ℕ) → (i : Fin (suc n)) → Fin (rank i) → ℕ
f (suc n) (fsuc i) j = 1

test : f 1 (fsuc fzero) fzero ≡ 1
test = refl

data _≤_ : ℕ → ℕ → Set where
  z≤n : {n : ℕ} → 0 ≤ n
  s≤s : {m n : ℕ} → m ≤ n → suc m ≤ suc n

weaken : {m n : ℕ} → Fin m → .(m ≤ n) → Fin n
weaken {n = suc n} fzero _ = fzero
weaken {n = suc n} (fsuc i) _ = fzero

tested : rank (weaken {m = 1} {n = 1} fzero (s≤s z≤n)) ≡ 0
tested = refl
|}
        );
      rejects
        (fin
       ^ {|
no-pattern : (n : ℕ) → (i : Fin (suc n)) → Fin (rank i) → ℕ
no-pattern (suc n) i j = 1
|}
        )
        "incomplete pattern matching";
      rejects
        (fin
       ^ {|
inhabited : (n : ℕ) → (i : Fin (suc (suc n))) → Fin (rank i) → ℕ
inhabited (suc n) (fsuc i) j = 1
|}
        )
        "incomplete pattern matching";
      rejects
        (fin
       ^ {|
size : (ℕ → ℕ) → Bool → ℕ
size g true = 2
size g false = g 0

blocked : (g : ℕ → ℕ) → (b : Bool) → (i : Fin (size g b)) → Fin (rank i) → ℕ
blocked g true (fsuc i) j = 1
|}
        )
        "incomplete pattern matching");
  it
    "should reject an omitted factor when its equation leaves every premise \
     inhabited" (fun () ->
      rejects
        {|
data Positive : ℕ → Set where
  positive : ∀ n → Positive (suc n)

record Multiple (m n : ℕ) : Set where
  constructor multiple
  field
    factor : ℕ
    equation : n ≡ factor * m

bad : ∀ {n m} → .{{_ : Positive m}} → Multiple m n → ℕ
bad {.(suc q * m)} {m} (multiple (suc q) refl) = q
|}
        "incomplete pattern matching");
  it "should refine a missing branch across packed word boundaries" (fun () ->
      let earlier =
        List.init 130 (fun slot -> "b" ^ string_of_int slot)
        |> String.concat " "
      in
      accepts
        (fin
        ^ Printf.sprintf
            "wide : (%s : Bool) → (n : ℕ) → (i : Fin (suc n)) → Fin (rank i) → ℕ\n\
             wide %s (suc n) (fsuc i) j = 1\n"
            earlier earlier));
  it "should prove a missing case empty by splitting what the clauses split"
    (fun () ->
      (* As [Data.Integer.Properties.*-cancelʳ-≤-pos]: at [pos zero] and
         [neg _] no clause applies. Splitting [k], which every clause
         matches, and then its field, leaves [Positive k] or the proof
         empty. Agda 2.8.0 reaches this by splitting [k] before [j]. *)
      let source ~proof clauses =
        {|
record ⊤ : Set where
  constructor tt

data Z : Set where
  pos : ℕ → Z
  neg : ℕ → Z

Positive : Z → Set
Positive (pos (suc _)) = ⊤
Positive _ = ⊥

scale : Z → Z → Z
scale (pos zero) k = pos zero
scale (pos (suc m)) k = k
scale (neg m) (pos zero) = pos zero
scale (neg m) (pos (suc n)) = neg m
scale (neg m) (neg n) = pos m

data _≤′_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤′ n
  s≤s : ∀ {m n} → m ≤′ n → suc m ≤′ suc n

data _≼_ : Z → Z → Set where
  pp : ∀ {m n} → |}
        ^ proof
        ^ {|pos m ≼ pos n
  np : ∀ {m n} → neg m ≼ pos n
  nn : ∀ {m n} → neg m ≼ neg n

f : ∀ i j k → .{_ : Positive k} → scale i k ≼ scale j k → ℕ
f (neg m) (neg n) (pos (suc o)) nn = 0
f (neg _) (pos _) (pos (suc o)) _ = 0
f (pos zero) (pos zero) (pos (suc o)) _ = 0
f (pos zero) (pos (suc _)) (pos (suc o)) _ = 0
f (pos (suc m)) (pos (suc n)) (pos (suc o)) _ = 0
|}
        ^ clauses
      in
      accepts
        (source ~proof:"" "f (pos (suc _)) (pos zero) (pos (suc o)) _ = 0\n");
      accepts
        (source ~proof:"m ≤′ n → "
           "f (pos (suc _)) (pos zero) (pos (suc o)) (pp ())\n");
      (* The case [pos (suc _)], [pos zero] has a value. *)
      rejects (source ~proof:"" "")
        "no clause covers (pos (suc n)) (pos 0) (k) (_) (_)";
      (* It is empty here, but only through a split of the indexed proof
         after the splits of [k] and its field. Agda 2.8.0 rejects it. *)
      rejects
        (source ~proof:"m ≤′ n → " "")
        "no clause covers (pos (suc n)) (pos 0) (k) (_) (_)");
  it "should ensure that a no-eta record needs the pattern directive" (fun () ->
      rejects
        "record R : Set where\n\
        \  no-eta-equality\n\
        \  constructor r\n\
        \  field x : ℕ\n\
         f : R → ℕ\n\
         f (r n) = n\n"
        "cannot match on the record R: it has no eta-equality and no pattern \
         directive";
      accepts
        "record R : Set where\n\
        \  no-eta-equality\n\
        \  pattern\n\
        \  constructor r\n\
        \  field x : ℕ\n\
         f : R → ℕ\n\
         f (r n) = n\n";
      (* A recursive record has no eta by default and can still be matched. *)
      accepts
        "data Maybe (A : Set) : Set where\n\
        \  nothing : Maybe A\n\
        \  just : A → Maybe A\n\
         record L : Set where\n\
        \  inductive\n\
        \  constructor l\n\
        \  field\n\
        \    hd : ℕ\n\
        \    tl : Maybe L\n\
         f : L → ℕ\n\
         f (l n _) = n\n");
  it "should ensure that a record with an empty field is empty" (fun () ->
      let records =
        {|
data Empty : Set where
record Irr (A : Set) : Set where
  constructor [_]
  field .irr : A
record _×_ (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B
|}
      in
      accepts
        (records
       ^ {|
a : {W : Set} → Irr Empty → W
a ()
b : {W : Set} → .(Irr Empty) → W
b ()
c : {W : Set} → ℕ × (ℕ × Irr Empty) → W
c ()
d : {W : Set} → ℕ × (1 ≡ 2) → W
d ()
e : {W : Set} → (n : ℕ) → (n ≡ 1) × (n ≡ 2) → W
e n (refl , ())
-- A case with such an argument needs no clause.
f : Bool → Irr Empty → ℕ
f true x = 1
|}
        );
      rejects (records ^ "a : {W : Set} → ℕ × ℕ → W\na ()\n") "not absurd";
      (* A datatype is empty only when no constructor applies, whatever the
     constructors take. *)
      rejects
        (records
       ^ "data Box : Set where\n\
         \  box : Empty → Box\n\
          a : {W : Set} → Box → W\n\
          a ()\n")
        "this pattern is not absurd: the constructor box applies";
      (* A record without eta-equality is not looked into. *)
      rejects
        (records
       ^ {|
record R : Set where
  no-eta-equality
  constructor mk
  field x : Empty
a : {W : Set} → R → W
a ()
|}
        )
        "this pattern is not absurd: the constructor mk applies";
      rejects
        (records
       ^ {|
record R : Set where
  inductive
  constructor mk
  field
    x : Empty
    next : R
a : {W : Set} → R → W
a ()
|}
        )
        "this pattern is not absurd: the constructor mk applies");
  it "should ensure that an irrelevant field of an empty type is absurd"
    (fun () ->
      let records =
        {|
record ⊤ : Set where
data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} → m ≤ n → suc m ≤ suc n
IsSuc : ℕ → Set
IsSuc zero = ⊥
IsSuc (suc _) = ⊤
record NonZero (n : ℕ) : Set where
  field nonZero : IsSuc n
record Small : Set where
  constructor small
  field
    {d} : ℕ
    .{{nz}} : NonZero d
    le : d ≤ 1
|}
      in
      (* The split on [le] decides [d] before the absurd field is checked,
         and the case [d = 0] needs no clause. *)
      accepts
        (records
       ^ {|
big : Small → ℕ
big (small {{()}} z≤n)
big (small (s≤s z≤n)) = 1
only : Small → ℕ
only (small (s≤s z≤n)) = 1
|}
        );
      rejects
        (records ^ "bad : Small → ⊥\nbad (small {{()}} (s≤s z≤n))\n")
        "this pattern is not absurd: the type NonZero 1 is not known to be \
         empty";
      rejects
        (records ^ "bad : Small → ℕ\nbad (small z≤n) = 0\n")
        "incomplete pattern matching");
  it "should ensure that an empty record pattern leaves every field open"
    (fun () ->
      let pair =
        "record P : Set where\n\
        \  constructor _,_\n\
        \  field\n\
        \    fst : ℕ\n\
        \    snd : ℕ\n"
      in
      accepts (pair ^ "f : P → ℕ\nf record {} = 0\n");
      (* No record type matches, so no clause covers the case. *)
      rejects
        (pair ^ "f : ℕ → ℕ\nf record {} = 0\n")
        "incomplete pattern matching");
  it "should ensure that clauses that cannot be reached are rejected" (fun () ->
      rejects "f : ℕ → ℕ\nf n = n\nf zero = 1\n" "unreachable";
      rejects "f : Bool → ℕ\nf true = 0\nf false = 1\nf _ = 2\n" "unreachable";
      rejects "f : Bool → ℕ\nf false = 0\nf true\n" "no right-hand side");
  it "should ensure that later clauses fill the remaining cases" (fun () ->
      accepts
        {|
_==_ : ℕ → ℕ → Bool
zero == zero = true
suc m == suc n = m == n
_ == _ = false
a : (3 == 3) ≡ true
a = refl
b : (3 == 4) ≡ false
b = refl
c : (0 == 4) ≡ false
c = refl
|});
  it "should ensure that definitions compute by their clauses" (fun () ->
      accepts
        {|
_++_ : {A : Set} → List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)
a : (1 ∷ 2 ∷ []) ++ (3 ∷ []) ≡ 1 ∷ 2 ∷ 3 ∷ []
a = refl
left-identity : (xs : List ℕ) → [] ++ xs ≡ xs
left-identity xs = refl
|};
      (* The second argument is not inspected, so this is not by computation. *)
      rejects
        {|
_++_ : {A : Set} → List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)
right-identity : (xs : List ℕ) → xs ++ [] ≡ xs
right-identity xs = refl
|}
        "!=<");
  it "should ensure that an undecided split waits for another" (fun () ->
      (* Matching the equation first is undecided until the Boolean is known. *)
      accepts
        {|
pick : Bool → ℕ
pick true = 1
pick false = 2
f : (b : Bool) → pick b ≡ 1 → Bool
f true refl = true
f false ()
|});
  it "should ensure that arities and argument counts are checked" (fun () ->
      rejects "f : ℕ → ℕ\nf n m = n\n" "too many arguments";
      accepts
        {|
f : ℕ → ℕ → ℕ
f zero = λ m → m
f (suc n) m = n
a : f 0 5 ≡ 5
a = refl
b : f 3 5 ≡ 2
b = refl
|});
  it "should forward arguments to a shorter clause after a split" (fun () ->
      accepts
        {|
combine : ℕ → ℕ → ℕ
combine x zero = x
combine = λ x y → x + (y + y)

combine-zero : combine 3 0 ≡ 3
combine-zero = refl
combine-next : combine 3 4 ≡ 11
combine-next = refl

choose : ℕ → {A : Set} → Bool → A → A
choose n false x = x
choose n = λ b x → x

choose-true : choose 3 true 5 ≡ 5
choose-true = refl
|};
      rejects {|
bad : ℕ → ℕ → ℕ
bad n zero = n
bad n = 0
|} "!=<");
  it "should keep local declarations at the shorter clause's result type"
    (fun () ->
      accepts
        {|
with-result : Bool → ℕ → ℕ
with-result b zero = 1
with-result b with b
... | true = λ n → n + 8
... | false = λ n → n + 9

with-result-value : with-result true 2 ≡ 10
with-result-value = refl

where-result : ℕ → ℕ → ℕ
where-result n zero = 0
where-result n = add
  where
  add : ℕ → ℕ
  add m = n + m

where-result-value : where-result 3 5 ≡ 8
where-result-value = refl

rewrite-result : ℕ → ℕ → ℕ
rewrite-result n zero = n
rewrite-result n rewrite refl {x = n} = λ m → n + m

rewrite-result-value : rewrite-result 3 5 ≡ 8
rewrite-result-value = refl
|});
  it "should reject literal patterns on irrelevant and outer variables"
    (fun () ->
      rejects "f : .(n : ℕ) → ℕ\nf 0 = 0\nf _ = 1\n"
        "cannot match on an irrelevant argument";
      (* A text literal is split by its own rule, not as a constructor. *)
      rejects
        "open import Agda.Builtin.String\n\
         f : .String → ℕ\n\
         f \"a\" = 0\n\
         f _ = 1\n"
        "cannot match on an irrelevant argument";
      rejects "f : ℕ\nf 3 = 0\n" "too many arguments: the remaining type is";
      rejects
        {|
select : ℕ → ℕ
select n = helper
  where
  helper : ℕ
  helper with n
  ... | 0 = 1
  ... | _ = 2
|}
        "cannot with on a variable bound outside this definition");
  it "should select text literals column by column" (fun () ->
      accepts
        {|
open import Agda.Builtin.String
f : String → String → ℕ
f x "a" = 0
f "b" y = 1
f _ _ = 2
first-column : f "c" "a" ≡ 0
first-column = refl
second-column : f "b" "c" ≡ 1
second-column = refl
neither : f "c" "c" ≡ 2
neither = refl
|});
  it "should check a where block attached to a with clause" (fun () ->
      accepts
        {|
g : ℕ → ℕ
g n with n + 0
  where
  k : ℕ
  k = 0
... | zero = 0
... | suc m = m

t : g 3 ≡ 2
t = refl
|});
  it "should split another argument before a type that is still computed"
    (fun () ->
      (* [Levels n] is a pair only once the [Fin n] split makes [n] a
         successor. *)
      accepts
        {|
open import Agda.Builtin.Sigma
open import Agda.Builtin.Unit
data Fin : ℕ → Set where
  zero : ∀ {n} → Fin (suc n)
  suc : ∀ {n} → Fin n → Fin (suc n)
Levels : ℕ → Set
Levels zero = ⊤
Levels (suc n) = Σ ℕ (λ _ → Levels n)
pick : ∀ {n} → Levels n → Fin n → ℕ
pick (l , _) zero = l
pick (_ , ls) (suc k) = pick ls k
check : pick {2} (1 , 2 , tt) (suc zero) ≡ 2
check = refl
|};
      rejects
        {|
open import Agda.Builtin.Sigma
Levels : ℕ → Set
Levels zero = ℕ
Levels (suc n) = Σ ℕ (λ _ → Levels n)
first : ∀ {n} → Levels n → ℕ
first (l , _) = l
|}
        "it is not a defined datatype");
  it "should eliminate from Prop as the Prop elimination model" (fun () ->
      (* [PropElimination] in patterns.agda (decision 0508). Pinned Agda
         2.8.0 gives the same five answers. *)
      let declarations =
        "data Two : Prop where\n\
        \  l r : Two\n\
         data Empty : Prop where\n\
         record Unit : Set where\n\
         data Void : Set where\n\
         data Boxed : Prop where\n\
        \  box : ℕ → Boxed\n"
      in
      let prop = "{-# OPTIONS --prop #-}\n" in
      let rule =
        "cannot split on a datatype in Prop unless the target is in Prop"
      in
      (* A large elimination from two constructors. *)
      rejects ~options:prop
        (declarations ^ "f : Two → Set\nf l = Unit\nf r = Void\n")
        rule;
      (* From an empty proposition, even into Set. *)
      accepts ~options:prop (declarations ^ "g : Empty → Set\ng ()\n");
      (* Into a proposition. *)
      accepts ~options:prop (declarations ^ "h : Two → Two\nh l = r\nh r = l\n");
      (* Projecting a relevant field. *)
      rejects ~options:prop
        (declarations ^ "u : Boxed → ℕ\nu (box n) = n\n")
        rule;
      accepts ~options:prop (declarations ^ "k : Boxed → Two\nk (box n) = l\n"));
  it "should reject a later proof when a cubical split transports arguments"
    (fun () ->
      let declarations =
        "data S : Set where s : S\n\
         data P : Prop where proof : P\n\
         data At : S → Set where here : At s\n"
      in
      let indexed =
        declarations ^ "f : (x : S) → At x → P → S\nf .s here q = s\n"
      in
      List.iter
        (fun mode ->
          let options =
            "{-# OPTIONS " ^ mode ^ " --prop -WnoUnsupportedIndexedMatch #-}\n"
          in
          rejects ~options indexed
            "cannot generate a transport clause for f: a later argument has \
             type P in Prop";
          accepts ~options
            (declarations ^ "f : (x : S) → P → At x → S\nf .s q here = s\n");
          accepts ~options (declarations ^ "g : S → P → S\ng s q = s\n"))
        [ "--cubical"; "--erased-cubical"; "--cubical-compatible" ];
      accepts ~options:"{-# OPTIONS --prop --without-K #-}\n" indexed);
  it "should split a proof only for a proof, unless no case is left" (fun () ->
      let prop = "{-# OPTIONS --prop #-}\n" in
      let two = "data Two : Prop where\n  one two : Two\n" in
      let rule =
        "cannot split on a datatype in Prop unless the target is in Prop"
      in
      rejects ~options:prop
        (two ^ "which : Two → Bool\nwhich one = true\nwhich two = false\n")
        rule;
      rejects ~options:prop
        (two
       ^ "which : Two → Bool\n\
          which t with t\n\
          ... | one = true\n\
          ... | two = false\n")
        rule;
      rejects ~options:prop
        (two ^ "which : Two → Bool\nwhich = λ { one → true ; two → false }\n")
        rule;
      rejects ~options:prop
        (two
       ^ "record Box : Set where\n\
         \  constructor box\n\
         \  field unbox : Two\n\
          which : Box → Bool\n\
          which (box one) = true\n\
          which (box two) = false\n")
        rule;
      rejects ~options:prop
        {|
record Acc : Prop where
  inductive
  constructor acc
  field next : ℕ → Acc

depth : Acc → ℕ
depth (acc next) = 0
|}
        rule;
      accepts ~options:prop
        {|
data Either (P Q : Prop) : Prop where
  left  : P → Either P Q
  right : Q → Either P Q

swap : {P Q : Prop} → Either (Either P Q) Q → Either Q P
swap (left (left p))  = right p
swap (left (right q)) = left q
swap (right q)        = left q

data Empty : Prop where

data _≐_ (x : ℕ) : ℕ → Prop where
  same : x ≐ x

absurd : 0 ≐ 1 → ℕ
absurd ()

record ⊤ : Prop where
  constructor tt

unit : ⊤ → ℕ
unit tt = 0
|});
  it "should require evidence for a hidden proof" (fun () ->
      let prop = "{-# OPTIONS --prop #-}\n" in
      let empty = "data Empty : Prop where\n" in
      rejects ~options:prop
        (empty ^ "f : {p : Empty} → ℕ\nf = 0\n\ng : ℕ\ng = f\n")
        "unsolved metavariable";
      rejects ~options:prop
        (empty
       ^ "record R : Set where\n\
         \  field\n\
         \    n : ℕ\n\
         \    p : Empty\n\
          r : R\n\
          r = record { n = 0 }\n")
        "unsolved metavariable";
      accepts ~options:prop
        "record ⊤ : Prop where\n\
        \  constructor tt\n\
         f : {p : ⊤} → ℕ\n\
         f = 0\n\n\
         g : ℕ\n\
         g = f\n");
  it "should prove a missing case empty only without a proof to decide"
    (fun () ->
      let prop = "{-# OPTIONS --prop #-}\n" in
      accepts ~options:prop
        "data Zero : ℕ → Prop where\n\
        \  zero! : Zero 0\n\
         f : (n : ℕ) → Zero n → ℕ\n\
         f zero _ = 0\n";
      rejects ~options:prop
        "data Small : ℕ → Prop where\n\
        \  zero! : Small 0\n\
        \  one! : Small 1\n\
         f : (n : ℕ) → Small n → ℕ\n\
         f zero _ = 0\n"
        "incomplete pattern matching")
