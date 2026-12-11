let describe = Test.describe

open Source_cases

let () =
  describe "copatterns" @@ fun it ->
  let pair =
    {|
record _×_ (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B
open _×_
|}
  in

  let sigma =
    {|
record Σ (A : Set) (B : A → Set) : Set where
  constructor _,_
  field
    π₁ : A
    π₂ : B π₁
open Σ
T : Bool → Set
T true = ℕ
T false = Bool
|}
  in

  let irrelevant =
    {|
record Irr (A : Set) : Set where
  constructor [_]
  field .irr : A
open Irr
|}
  in
  it "should ensure that a function is defined by the fields of its result"
    (fun () ->
      (* Written before the function or after it, the projection is the same. *)
      accepts
        (pair
       ^ {|
before : ℕ → ℕ × Bool
fst (before n) = suc n
snd (before n) = true
after : ℕ → ℕ × Bool
after n .fst = suc n
after n .snd = true
a : fst (before 2) ≡ 3
a = refl
b : after 2 .snd ≡ true
b = refl
c : ∀ n → before n ≡ (suc n , true)
c n = refl
d : ∀ n → before n ≡ after n
d n = refl
constant : ℕ × Bool
fst constant = 0
snd constant = false
e : constant ≡ (0 , false)
e = refl
|}
        ));
  it "should ensure that a missing field is covered by an empty argument"
    (fun () ->
      (* Every value of [Lift ⊥] holds a [⊥], so [f] and [g] need no
         clause; with a type that has values they do. *)
      let record_ =
        {|
record Lift (A : Set) : Set where
  field lower : A
record R : Set₁ where
  field
    A : Set
    f : A → ℕ
    g : ∀ {a : A} → f a ≡ f a
open R
|}
      in
      accepts (record_ ^ "r : R\nr .A = Lift ⊥\n");
      (* The empty part can be a later field, and a later argument. *)
      accepts
        {|
record Pair (A B : Set) : Set where
  field
    fst : A
    snd : B
record S : Set₁ where
  field
    A : Set
    h : (ℕ → ℕ) → A → ℕ
open S
s : S
s .A = Pair ℕ ⊥
|};
      rejects
        (record_ ^ "r : R\nr .A = ℕ\n")
        "incomplete pattern matching: no clause defines the field f of r");
  it "should ensure that a qualified projection copy names its projection"
    (fun () ->
      (* [R.x] after [open M ℕ] is a copy that still projects. *)
      accepts
        {|
module M (A : Set) where
  record R : Set where
    field x : A
open M ℕ
r : R
r .R.x = 3
t : R.x r ≡ 3
t = refl
|});
  it "should ensure that fields match, recurse, and use with" (fun () ->
      accepts
        (pair
       ^ {|
count : ℕ → ℕ × Bool
fst (count zero) = 0
fst (count (suc n)) = fst (count n)
snd (count zero) = true
snd (count (suc n)) = false
a : count 3 ≡ (0 , false)
a = refl
choose : ℕ → ℕ × Bool
fst (choose n) with n
... | zero = 1
... | suc m = m
snd (choose n) = true
b : fst (choose 0) ≡ 1
b = refl
c : fst (choose 5) ≡ 4
c = refl
|}
        );
      (* The clauses of the fields may alternate. *)
      accepts
        (pair
       ^ {|
flip : Bool → ℕ × Bool
fst (flip true) = 1
snd (flip true) = false
fst (flip false) = 0
snd (flip false) = true
a : flip false ≡ (0 , true)
a = refl
|}
        ));
  it "should ensure that projections nest and take further arguments" (fun () ->
      accepts
        (pair
       ^ {|
nest : ℕ → (ℕ × Bool) × ℕ
fst (fst (nest n)) = n
snd (fst (nest n)) = false
snd (nest n) = n + n
a : nest 2 ≡ ((2 , false) , 4)
a = refl
later : ℕ → (ℕ × Bool) × ℕ
later n .fst .fst = n
later n .fst .snd = false
later n .snd = n + n
b : ∀ n → nest n ≡ later n
b n = refl
function : ℕ → (ℕ → ℕ) × Bool
fst (function n) m = n + m
snd (function n) = true
c : fst (function 2) 3 ≡ 5
c = refl
|}
        ));
  it "should ensure that hidden arguments stay in place" (fun () ->
      accepts
        (pair
       ^ {|
r : {A : Set} → ℕ → {B : Set} → ℕ × Bool
fst (r n) = n
snd (r {A} n {B}) = true
a : fst (r {ℕ} 4 {Bool}) ≡ 4
a = refl
|}
        );
      rejects
        (pair ^ "r : ℕ → ℕ → ℕ × Bool\nfst (r n) = n\nsnd (r n m) = true\n")
        "the projection fst applies to r after its 2 explicit arguments, but 1 \
         are matched here");
  it "should ensure that a later field sees the fields given before it"
    (fun () ->
      accepts
        (sigma ^ "dep : Bool → Σ Bool T\nπ₁ (dep b) = true\nπ₂ (dep b) = 5\n");
      (* A field is known to the clauses that follow all of its own. *)
      rejects
        (sigma ^ "dep : Bool → Σ Bool T\nπ₂ (dep b) = 5\nπ₁ (dep b) = true\n")
        "unsolved constraint";
      rejects
        (sigma
       ^ {|
dep : Bool → Σ Bool T
π₁ (dep true) = true
π₂ (dep false) = 5
π₁ (dep false) = true
π₂ (dep true) = 5
|}
        )
        "unsolved constraint");
  it "should ensure that every field must be defined and belong to the result"
    (fun () ->
      rejects
        (pair ^ "p : ℕ → ℕ × Bool\nfst (p n) = suc n\n")
        "incomplete pattern matching: no clause defines the field snd of p";
      rejects
        (pair ^ "p : ℕ → ℕ\nfst (p n) = suc n\n")
        "p cannot be defined by projections: its result type Nat is not a \
         record type";
      rejects
        (pair ^ sigma ^ "p : ℕ → ℕ × Bool\nπ₁ (p n) = true\nsnd (p n) = true\n")
        "π₁ is not a field of the record type Nat × Bool";
      rejects (pair ^ "fst (p n) = 1\n") "missing type signature for p");
  it "should ensure that recursion through a field must decrease" (fun () ->
      rejects
        (pair ^ "p : ℕ → ℕ × Bool\nfst (p n) = fst (p n)\nsnd (p n) = true\n")
        "termination checking failed";
      rejects
        (pair ^ "p : ℕ → ℕ × Bool\nfst (p n) = 0\nsnd (p n) = snd (p (suc n))\n")
        "termination checking failed");
  it
    "should ensure that an irrelevant field may take irrelevant arguments apart"
    (fun () ->
      accepts
        (irrelevant
       ^ {|
keep : {A : Set} → .(Irr A) → Irr A
irr (keep [ a ]) = a
pick : .Bool → Irr ℕ
irr (pick true) = 1
irr (pick false) = 0
local : .ℕ → Irr ℕ
irr (local n) = helper n
  where
  helper : ℕ → ℕ
  helper m = m
|}
        );
      (* Outside an irrelevant field the argument stays out of reach. *)
      rejects
        (irrelevant ^ "bad : {A : Set} → .(Irr A) → Irr A\nbad [ a ] = [ a ]\n")
        "cannot match on an irrelevant argument");
  it "should ensure that forms that are not implemented are named" (fun () ->
      rejects
        (pair
       ^ {|
mixed : ℕ → ℕ × Bool
mixed zero = 0 , true
fst (mixed (suc n)) = n
snd (mixed (suc n)) = false
|}
        )
        "unsupported: clauses of mixed both with and without a projection");
  let guarded = "{-# OPTIONS --guardedness #-}\n" in
  let stream =
    {|
record Stream (A : Set) : Set where
  coinductive
  field
    hd : A
    tl : Stream A
open Stream
|}
  in
  it "should ensure that a value without eta unfolds only when projected"
    (fun () ->
      accepts ~options:guarded
        (stream
       ^ {|
repeat : {A : Set} → A → Stream A
hd (repeat a) = a
tl (repeat a) = repeat a
a : hd (tl (repeat 3)) ≡ 3
a = refl
b : tl (repeat 3) ≡ repeat 3
b = refl
|}
        );
      (* Without eta a definition by projections is not its constructor
         applied to its fields. *)
      rejects
        {|
record Wrap : Set where
  no-eta-equality
  constructor wrap
  field unwrap : ℕ
open Wrap
w : ℕ → Wrap
unwrap (w n) = n
a : unwrap (w 2) ≡ 2
a = refl
b : w 2 ≡ wrap 2
b = refl
|}
        "!=");
  it "should ensure that only a call under a copattern is guarded" (fun () ->
      rejects
        (stream ^ "ones : Stream ℕ\nhd ones = 1\ntl ones = ones\n")
        "termination checking failed for ones-tl";
      (* The call must not be projected again or passed to a function. *)
      List.iter
        (fun clause ->
          rejects ~options:guarded
            (stream
           ^ "id : {A : Set} → A → A\n\
              id x = x\n\
              bad : ℕ → Stream ℕ\n\
              hd (bad n) = n\n" ^ clause)
            "termination checking failed for bad-tl")
        [ "tl (bad n) = tl (bad n)\n"; "tl (bad n) = id (bad n)\n" ];
      (* A projection that does not return the record does not guard. *)
      rejects ~options:guarded
        {|
record R : Set where
  coinductive
  field
    a : ℕ
    b : R
open R
f : ℕ → R
a (f n) = a (f n)
b (f n) = f n
|}
        "termination checking failed for f-a";
      accepts ~options:guarded
        (stream
       ^ {|
mutual
  f : ℕ → Stream ℕ
  hd (f n) = n
  tl (f n) = g n
  g : ℕ → Stream ℕ
  g n = f (suc n)
|}
        ));
  it "should ensure that a pattern-matching lambda can define by copatterns"
    (fun () ->
      accepts ~options:guarded
        (pair ^ stream
       ^ {|
p : ℕ × Bool
p = λ where
  .fst → 1
  .snd → true
a : p ≡ (1 , true)
a = refl
from : ℕ → Stream ℕ
from n = λ where
  .hd → n
  .tl → from (suc n)
b : hd (tl (from 3)) ≡ 4
b = refl
|}
        );
      rejects ~options:guarded
        (stream
       ^ "bad : ℕ → Stream ℕ\nbad n = λ where\n  .hd → n\n  .tl → tl (bad n)\n"
        )
        "termination checking failed for bad");
  it "should ensure that no clause matches on a coinductive record" (fun () ->
      rejects ~options:guarded
        (stream ^ "f : Stream ℕ → ℕ\nf record { hd = h ; tl = t } = h\n")
        "pattern matching on coinductive types is not allowed");
  it "should reject an ellipsis among copattern clauses without a with"
    (fun () ->
      let pair =
        "record P : Set where\n  field\n    fst : ℕ\n    snd : ℕ\nopen P\n"
      in
      rejects
        (pair ^ "p : P\n... | x = 0\np .fst = 0\np .snd = 1\n")
        "an ellipsis needs a preceding with clause";
      rejects
        (pair ^ "p : P\np .fst = 0\n... | x = 0\np .snd = 1\n")
        "an ellipsis needs a preceding with clause");
  it "should ensure that a copattern can project a closed operator" (fun () ->
      accepts ~options:guarded
        (stream ^ "⟦_⟧ : ℕ → Stream ℕ\nhd ⟦ n ⟧ = n\ntl ⟦ n ⟧ = ⟦ suc n ⟧\n"))
