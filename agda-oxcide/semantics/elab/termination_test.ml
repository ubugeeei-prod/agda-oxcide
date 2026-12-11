let describe = Test.describe

open Source_cases

let () =
  describe "termination" @@ fun it ->
  it "should ensure that structural recursion terminates" (fun () ->
      accepts
        {|
double : ℕ → ℕ
double zero = zero
double (suc n) = suc (suc (double n))
half : ℕ → ℕ
half zero = zero
half (suc zero) = zero
half (suc (suc n)) = suc (half n)
length : {A : Set} → List A → ℕ
length [] = 0
length (_ ∷ xs) = suc (length xs)
|});
  it "should place a constructor one step above its fields" (fun () ->
      (* Upstream's compareTerm': [n , n] is at most [suc n], so the field
         taken from the with-pattern is below it. *)
      let pair = "data _×_ (A B : Set) : Set where\n  _,_ : A → B → A × B\n" in
      let source pattern =
        pair ^ {|
f : ℕ → ℕ
f zero = zero
f (suc n) with |} ^ pattern
        ^ "\n... | a , b = f a\n"
      in
      accepts (source "n , n");
      (* A field equal to the pattern leaves the pair above it, and a
         nullary field is unrelated. Agda 2.8.0 rejects both. *)
      rejects (source "suc n , n") "does not decrease";
      rejects (source "n , zero") "does not decrease");
  it "should not place a record constructor above its fields" (fun () ->
      (* [g]'s call wraps [x], which is at most the record pattern
         [x , y], in [w]. Agda 2.8.0 accepts it when [w] constructs a
         record, with or without eta, and rejects it when [w] is a datatype
         constructor. *)
      let source wrapper =
        wrapper
        ^ {|
data D : Set where
  leaf : D
  c : D → D

record P : Set where
  constructor _,_
  field
    fst snd : D

mutual
  f : W D → ℕ
  f (w leaf) = 0
  f (w (c x)) = g (x , x)

  g : P → ℕ
  g (x , y) = f (w x)
|}
      in
      accepts
        (source
           "record W (A : Set) : Set where\n  constructor w\n  field un : A\n");
      accepts
        (source
           "record W (A : Set) : Set where\n\
           \  pattern\n\
           \  no-eta-equality\n\
           \  constructor w\n\
           \  field un : A\n");
      rejects
        (source "data W (A : Set) : Set where\n  w : A → W A\n")
        "does not decrease");
  it "should compare an implicit function passed on as itself" (fun () ->
      (* [wf] is elaborated as [λ {y} → wf {_y}] against the implicit
         function type of the field. Upstream instantiates and eta-contracts
         the arguments of a call, so [acc wf] rebuilds the pattern. *)
      let source argument =
        {|
data _≤′_ (m : ℕ) : ℕ → Set where
  ≤′-refl : m ≤′ m
  ≤′-step : ∀ {n} → m ≤′ n → m ≤′ suc n

data Acc (x : ℕ) : Set where
  acc : (∀ {y} → suc y ≤′ x → Acc y) → Acc x

data Big (n : ℕ) : Set where
  big : ∀ {y} → suc y ≤′ n → Big n

postulate
  mk : ∀ {n} → Big n
  weaken : ∀ {y x} → suc y ≤′ x → suc y ≤′ x

mutual
  down : ∀ {n} → Acc n → Big n → ℕ
  down (acc wf) (big p) = again (wf p)

  again : ∀ {n} → Acc n → ℕ
  again (acc wf) = down (acc |}
        ^ argument ^ ") mk\n"
      in
      accepts (source "wf");
      accepts (source "(λ {y} p → wf {y} p)");
      (* A lambda that does more than pass its argument on is unrelated.
         Agda 2.8.0 rejects it. *)
      rejects (source "(λ p → wf (weaken p))") "does not decrease";
      rejects (source "(λ {y} p → wf {y} (weaken p))") "does not decrease");
  it "should look through a let definition as upstream substitutes it"
    (fun () ->
      accepts
        {|
g : ℕ → ℕ
g zero = zero
g (suc n) = let m = n in h m
  where
  h : ℕ → ℕ
  h k = g k

f : ℕ → ℕ
f zero = zero
f (suc n) =
  let id : ℕ → ℕ
      id x = x
  in f (id n)
|};
      rejects {|
g : ℕ → ℕ
g zero = zero
g (suc n) = let m = suc n in g m
|}
        "does not decrease";
      rejects
        {|
f : ℕ → ℕ
f zero = zero
f (suc n) =
  let id : ℕ → ℕ
      id x = x
  in f (id (suc n))
|}
        "does not decrease");
  it "should ensure that a call that does not decrease is rejected" (fun () ->
      rejects "loop : ℕ → ℕ\nloop n = loop n\n"
        "termination checking failed for loop";
      rejects "grow : ℕ → ℕ\ngrow n = grow (suc n)\n"
        "termination checking failed for grow";
      rejects "bad : ℕ → ℕ\nbad zero = zero\nbad (suc n) = bad (suc n)\n"
        "termination checking failed for bad";
      rejects "x : ℕ\nx = x\n" "termination checking failed for x");
  it "should ensure that an INLINE function never hides a call" (fun () ->
      (* The pragma alone proves nothing: without descent the call fails. *)
      rejects
        "compose : (ℕ → ℕ) → (ℕ → ℕ) → ℕ → ℕ\n\
         compose f g = λ x → f (g x)\n\
         {-# INLINE compose #-}\n\
         loop : ℕ → ℕ\n\
         loop = compose suc loop\n"
        "termination checking failed for loop";
      (* An argument the body drops keeps its call, so it is not inlined. *)
      rejects
        "const : ℕ → ℕ → ℕ\n\
         const x _ = x\n\
         {-# INLINE const #-}\n\
         f : ℕ → ℕ\n\
         f x = const zero (f x)\n"
        "termination checking failed for f";
      (* Without the pragma, the composition is an opaque call. *)
      rejects
        "compose : (ℕ → ℕ) → (ℕ → ℕ) → ℕ → ℕ\n\
         compose f g = λ x → f (g x)\n\
         down : ℕ → ℕ\n\
         down zero = zero\n\
         down (suc n) = compose suc down n\n"
        "termination checking failed for down";
      accepts
        "compose : (ℕ → ℕ) → (ℕ → ℕ) → ℕ → ℕ\n\
         compose f g = λ x → f (g x)\n\
         {-# INLINE compose #-}\n\
         down : ℕ → ℕ\n\
         down zero = zero\n\
         down (suc n) = compose suc down n\n");
  it "should substitute inlined arguments without capture or escape" (fun () ->
      (* Conformance with `substitute-weakened` and `substitute-scoped` in
         termination.agda, on terms with every binder shape. *)
      let open Core in
      let x = explicit "x" in
      let level = Sort (Universe (Var 0)) in
      let terms =
        [
          Var 0;
          Var 3;
          Def 7;
          Lam (x, App (Var 0, Var 1));
          Pi (x, Var 2, Lam (x, App (Var 1, Var 4)));
          App (Proj (Var 1, 0, 9), level);
          Lam (x, Pi (x, Var 1, Sort (Proposition (Var 2))));
        ]
      in
      let rec free_below bound depth = function
        | Var index -> index < depth + bound
        | Def _ | Con _ | Meta _ | Lit _
        | Sort
            ( Omega _ | Strict_omega _ | Proposition_omega _ | Interval_universe
            | Level_universe | Size_universe ) ->
            true
        | Lam (_, body) -> free_below bound (depth + 1) body
        | Pi (_, domain, body) ->
            free_below bound depth domain && free_below bound (depth + 1) body
        | App (fn, argument) ->
            free_below bound depth fn && free_below bound depth argument
        | Proj (record, _, _) -> free_below bound depth record
        | Sort (Universe level | Proposition level | Strict level) ->
            free_below bound depth level
      in
      for count = 0 to 3 do
        let arguments =
          Array.init count (fun slot -> App (Var slot, Lam (x, Var 0)))
        in
        List.iter
          (fun term ->
            Test.assert_eq ~expected:term
              (Termination.substitute count arguments
                 (Termination.shift 0 count term));
            let outer = 4 in
            if free_below (count + outer) 0 term then
              Test.require
                (free_below outer 0
                   (Termination.substitute count arguments term))
                "a substituted term escapes its scope")
          terms
      done);
  it "should keep exactly the arguments that occurs reports" (fun () ->
      (* Conformance with `substitute-keeps` and `substitute-ignores` in
         termination.agda: each argument is a distinct marker, so it is in
         the result exactly when `occurs` holds for its index. *)
      let open Core in
      let x = explicit "x" in
      let terms =
        [
          Var 0;
          Var 2;
          Lam (x, App (Var 1, Var 3));
          Pi (x, Var 0, Lam (x, App (Var 2, Var 0)));
          App (Proj (Var 1, 0, 9), Sort (Universe (Var 2)));
        ]
      in
      let rec mentions marker = function
        | Def id -> id = marker
        | Var _ | Con _ | Meta _ | Lit _
        | Sort
            ( Omega _ | Strict_omega _ | Proposition_omega _ | Interval_universe
            | Level_universe | Size_universe ) ->
            false
        | Lam (_, body) -> mentions marker body
        | Pi (_, domain, body) -> mentions marker domain || mentions marker body
        | App (fn, argument) -> mentions marker fn || mentions marker argument
        | Proj (record, _, _) -> mentions marker record
        | Sort (Universe level | Proposition level | Strict level) ->
            mentions marker level
      in
      for count = 1 to 3 do
        let arguments = Array.init count (fun index -> Def (100 + index)) in
        List.iter
          (fun term ->
            let result = Termination.substitute count arguments term in
            for index = 0 to count - 1 do
              Test.assert_eq
                ~expected:(Termination.occurs count index term)
                (mentions (100 + index) result)
            done)
          terms
      done);
  it "should preserve descent with a wide enclosing telescope" (fun () ->
      let parameters = List.init 144 (Printf.sprintf "n%d") in
      let source call =
        Printf.sprintf
          "module Wide (%s : ℕ) where\n\
          \  count : ℕ → ℕ\n\
          \  count zero = n0\n\
          \  count (suc n) = count %s\n"
          (String.concat " " parameters)
          call
      in
      accepts (source "n");
      rejects (source "(suc n)") "termination checking failed for count");
  it "should use the index shape established by an indexed pattern" (fun () ->
      let options = "{-# OPTIONS --without-K #-}\n" in
      let counter =
        {|
data Counter : ℕ → Set where
  finish : Counter zero
  step : {n : ℕ} → Counter n → Counter (suc n)

copy : {n : ℕ} → Counter n → Counter n
copy x = x

count : {n : ℕ} → Counter n → ℕ
count finish = zero
|}
      in
      accepts ~options
        (counter
       ^ {|
count (step rest) = suc (count (copy rest))

example : count (step (step finish)) ≡ 2
example = refl
|}
        );
      rejects ~options
        (counter ^ "count (step rest) = count (copy (step rest))\n")
        "termination checking failed for count";
      rejects ~options
        (counter ^ "count (step rest) = count (copy (step (step rest)))\n")
        "termination checking failed for count");
  it "should count descent only at datatypes without K" (fun () ->
      let options = "{-# OPTIONS --without-K #-}\n" in
      (* At the type [X], [f] is smaller than [wrap f] only because matching
         [refl] identified [X] with [WOne]. *)
      let wrapped =
        {|
data WOne : Set
FOne : Set

data WOne where
  wrap : FOne → WOne
FOne = ⊥ → WOne

postulate iso : WOne ≡ FOne

noo : (X : Set) → (WOne ≡ X) → X → ⊥
noo .WOne refl (wrap f) = noo FOne iso f
|}
      in
      rejects ~options wrapped "termination checking failed for noo";
      accepts wrapped;
      accepts ~options
        {|
data Tree : Set where
  leaf : Tree
  node : (ℕ → Tree) → Tree

depth : Tree → ℕ
depth leaf = zero
depth (node branch) = suc (depth (branch zero))

sum : {A : Set} → (A → ℕ) → List A → ℕ
sum f [] = zero
sum f (x ∷ xs) = f x + sum f xs
|});
  it "should ensure that lexicographic descent is found" (fun () ->
      accepts
        {|
ack : ℕ → ℕ → ℕ
ack zero n = suc n
ack (suc m) zero = ack m (suc zero)
ack (suc m) (suc n) = ack m (ack (suc m) n)
|};
      (* Arguments may swap as long as every cycle decreases. *)
      accepts {|
swap : ℕ → ℕ → ℕ
swap zero n = n
swap (suc m) n = swap n m
|});
  it "should ensure that mutual recursion is checked as a group" (fun () ->
      accepts
        {|
even : ℕ → Bool
odd : ℕ → Bool
even zero = true
even (suc n) = odd n
odd zero = false
odd (suc n) = even n
|};
      rejects {|
ping : ℕ → ℕ
pong : ℕ → ℕ
ping n = pong n
pong n = ping n
|}
        "termination checking failed");
  it "should combine a record projection with descent through a datatype"
    (fun () ->
      accepts
        {|
record More : Set
data Many : Set

record More where
  inductive
  constructor more
  field
    first : ℕ
    rest : Many

data Many where
  done : Many
  next : More → Many
open More

module _ (f : ℕ → ℕ) where
  map-more : More → More
  map-many : Many → Many

  first (map-more xs) = f (first xs)
  rest (map-more xs) = map-many (rest xs)

  map-many done = done
  map-many (next xs) = next (map-more xs)

example : first (map-more suc (more zero done)) ≡ suc zero
example = refl

count-more : More → ℕ
count-many : Many → ℕ
count-more xs = suc (count-many (xs .rest))
count-many done = zero
count-many (next xs) = count-more xs

two : count-many (next (more zero (next (more zero done)))) ≡ 2
two = refl
|});
  it "should reject a cycle that projects and rebuilds the same record"
    (fun () ->
      rejects
        {|
record Box : Set where
  constructor box
  field get : ℕ
open Box

from-box : Box → ℕ
from-nat : ℕ → ℕ
from-box x = from-nat (get x)
from-nat n = from-box (box n)
|}
        "termination checking failed");
  it "should require strict descent beyond eta-record wrappers" (fun () ->
      rejects
        {|
record WrapA : Set
record WrapB : Set

record WrapA where
  inductive
  constructor into-a
  field get-b : WrapB

record WrapB where
  inductive
  constructor into-b
  field get-a : WrapA
open WrapB

count-a : WrapA → ℕ
count-b : WrapB → ℕ
count-a (into-a value) = count-b value
count-b value = count-a (get-a value)
|}
        "termination checking failed");
  it
    "should ensure that recursion under a with or a local definition is tracked"
    (fun () ->
      accepts
        {|
_≤?_ : ℕ → ℕ → Bool
zero ≤? _ = true
suc m ≤? zero = false
suc m ≤? suc n = m ≤? n
insert : ℕ → List ℕ → List ℕ
insert x [] = x ∷ []
insert x (y ∷ ys) with x ≤? y
... | true = x ∷ y ∷ ys
... | false = y ∷ insert x ys
sum : List ℕ → ℕ
sum [] = 0
sum (x ∷ xs) = go x
  where
  go : ℕ → ℕ
  go n = n + sum xs
|};
      rejects {|
f : ℕ → ℕ
f n with n
... | m = f m
|}
        "termination checking failed");
  it "should ensure that a smaller argument must come from a pattern" (fun () ->
      (* The predecessor is computed, not matched, so nothing is known about it. *)
      rejects
        {|
pred : ℕ → ℕ
pred zero = zero
pred (suc n) = n
f : ℕ → ℕ
f zero = zero
f (suc n) = f (pred (suc n))
|}
        "termination checking failed for f";
      (* Nor is a call argument simplified by computation. *)
      rejects "g : ℕ → ℕ\ng zero = zero\ng (suc n) = g (0 + n)\n"
        "termination checking failed for g";
      (* An argument solved by unification is looked through. *)
      accepts
        {|
data Vec (A : Set) : ℕ → Set where
  [] : Vec A zero
  _∷ᵛ_ : ∀ {n} → A → Vec A n → Vec A (suc n)
count : ∀ {A} {n} → Vec A n → ℕ
count [] = 0
count (x ∷ᵛ xs) = suc (count xs)
|});
  it "should compare a local definition's calls where it is used" (fun () ->
      let tree =
        {|
data _∼_⊔_ : ℕ → ℕ → ℕ → Set where
  ∼+ : ∀ {n} → n ∼ suc n ⊔ suc n
  ∼0 : ∀ {n} → n ∼ n ⊔ n
  ∼- : ∀ {n} → suc n ∼ n ⊔ suc n
data Tree : ℕ → Set where
  leaf : Tree 0
  node : ∀ {l r h} → Tree l → Tree r → l ∼ r ⊔ h → Tree (suc h)
|}
      in
      (* Matching [bal] in the with-function shows that [h] decreases at
         the uses of [p]. *)
      accepts
        (tree
       ^ {|
g : ∀ {h} → Tree (suc h) → ℕ
g (node leaf _ _) = 0
g (node t@(node _ _ _) _ bal) using p ← g t with bal
... | ∼+ = p
... | ∼0 = p
... | ∼- = p
|}
        );
      (* Without that match the with-function knows nothing about [h]. *)
      rejects
        (tree
       ^ {|
g : ∀ {h} → Tree (suc h) → ℕ
g (node leaf _ _) = 0
g (node t@(node _ _ _) _ bal) using p ← g t with bal
... | _ = p
|}
        )
        "termination checking failed for g";
      (* A definition reached through another is used as well. *)
      rejects
        {|
data T : Set where
  leaf : T
  node : T → T → T
g : T → ℕ
g leaf = 0
g (node l@(node _ _) r) with l
... | leaf = 0
... | node _ _ using m ← g l = m
g (node leaf r) = 1
|}
        "termination checking failed for g");
  it "should follow a with-abstracted value into the clauses that match it"
    (fun () ->
      (* Pinned Agda 2.8.0 inlines with-functions to check termination and
         accepts each of these, and rejects the last. *)
      accepts
        {|
f : ℕ → ℕ
f zero = 0
f (suc n) with suc n
... | zero = 0
... | suc m = f m
|};
      accepts
        {|
f : ℕ → ℕ
f zero = 0
f (suc n) with 3
... | zero = 0
... | suc m = f n
|};
      accepts
        {|
f : ℕ → ℕ
f zero = 0
f (suc n) with 0
... | zero = f n
... | suc m = 0
|};
      accepts
        {|
record Pair : Set where
  constructor _,_
  field
    fst snd : ℕ

split : ℕ → Pair
split n = n , n

f : ℕ → ℕ
f zero = 0
f (suc n) with split n
... | (a , b) = f n
|};
      rejects "f : ℕ → ℕ\nf n with 2\n... | zero = 0\n... | suc m = f m\n"
        "termination checking failed for f");
  (* Sized cases agree with pinned Agda 2.8.0. A variable of type [Size< i]
     is below [i] only where Agda's [usableSizeVars] admits it. *)
  let sized = "{-# OPTIONS --sized-types #-}\n" in
  let unguarded = "{-# OPTIONS --sized-types --no-guardedness #-}\n" in
  let size = "open import Agda.Builtin.Size\n" in
  let accessible =
    size
    ^ {|data Acc (i : Size) : Set where
  acc : ((j : Size< i) → Acc j) → Acc i
|}
  in
  let unit = "record ⊤ : Set where\n" in
  let below declaration =
    size ^ unit ^ declaration
    ^ {|
postulate
  any : ∀ i → Below i
f : ∀ i → Below i → ⊤
f i (below j) = f j (any j)
|}
  in
  let thunk =
    {|record S (i : Size) : Set where
  coinductive
  field force : ∀ {j : Size< i} → S j
open S
|}
  in
  let successors =
    size
    ^ {|data Nat : Size → Set where
  zero : ∀ {i} → Nat (↑ i)
  suc : ∀ {i} → Nat i → Nat (↑ i)
postulate
  any : ∀ i → Nat i
|}
  in
  it "should not count a plain size argument below its bound" (fun () ->
      rejects ~options:sized
        (accessible
       ^ {|wf : ∀ i → (j : Size< i) → Acc j
wf i j = acc (wf j)
stuck : Acc ∞ → ⊥
stuck (acc f) = stuck (f ∞)
absurd : ⊥
absurd = stuck (wf (↑ ∞) ∞)
|}
        )
        "termination checking failed for wf";
      rejects ~options:sized
        (accessible
       ^ {|wf : ∀ i → (j : Size< i) → Acc j
wf i j = acc go
  where
  go : (k : Size< j) → Acc k
  go k = wf j k
|}
        )
        "termination checking failed for wf");
  it "should read the sizes of a clause with literal and equality patterns"
    (fun () ->
      (* [refl]'s target index is its parameter, which aliases no field,
         and the literal column binds nothing. *)
      accepts ~options:sized
        (below
           "data Below (i : Size) : Set where\n  below : Size< i → Below i\n"
        ^ {|g : (n : ℕ) → n ≡ n → ∀ i → Below i → ⊤
g 0 refl i (below j) = g 0 refl j (any j)
g (suc n) refl i b = g n refl i b
|}
        ));
  it "should count a size bound by a constructor pattern below its bound"
    (fun () ->
      accepts ~options:sized
        (size
       ^ {|data Nat (i : Size) : Set where
  zero : Nat i
  suc : (j : Size< i) → Nat j → Nat i
postulate
  sub : ∀ i → Nat i → Nat ∞ → Nat i
div : ∀ i → Nat i → Nat ∞ → Nat i
div i zero m = zero
div i (suc j n) m = suc j (div j (sub j n m) m)
|}
        );
      (* The index of the constructor's target identifies its field with
         the matched variable's index. *)
      accepts ~options:sized
        (size
       ^ {|data Nat : Size → Set where
  zero : ∀ {i} → Nat i
  suc : ∀ {i} (j : Size< i) → Nat j → Nat i
postulate
  sub : ∀ {i} → Nat i → Nat ∞ → Nat i
div : ∀ i → Nat i → Nat ∞ → Nat i
div i zero m = zero
div i (suc j n) m = suc j (div j (sub n m) m)
|}
        );
      accepts ~options:sized
        (below
           "data Below (i : Size) : Set where\n  below : Size< i → Below i\n");
      accepts ~options:sized
        (below
           "record Below (i : Size) : Set where\n\
           \  inductive\n\
           \  no-eta-equality\n\
           \  pattern\n\
           \  constructor below\n\
           \  field j : Size< i\n");
      (* A record with eta, or one not declared inductive, may be
         coinductive for all Agda knows. *)
      rejects ~options:sized
        (below
           "record Below (i : Size) : Set where\n\
           \  constructor below\n\
           \  field j : Size< i\n")
        "termination checking failed for f";
      rejects ~options:sized
        (below
           "record Below (i : Size) : Set where\n\
           \  no-eta-equality\n\
           \  pattern\n\
           \  constructor below\n\
           \  field j : Size< i\n")
        "termination checking failed for f");
  it "should count sizes after a coinductive projection only" (fun () ->
      (* The clause is eta-expanded over [(k : Size< j) → S k]. *)
      accepts ~options:unguarded
        (size
       ^ {|record S (i : Size) : Set where
  coinductive
  field force : (k : Size< i) → S k
open S
f : ∀ i → (j : Size< i) → S j
f i j .force = f j
|}
        );
      rejects ~options:sized
        (size
       ^ {|record R (i : Size) : Set where
  inductive
  no-eta-equality
  field out : (j : Size< i) → R j
open R
f : ∀ i → R i
f i .out j = f j
|}
        )
        "termination checking failed for f-out";
      (* A column without structural descent under --without-K still offers
         its variable. *)
      accepts
        ~options:"{-# OPTIONS --sized-types --without-K --no-guardedness #-}\n"
        (size
       ^ {|record S (i : Size) : Set₁ where
  coinductive
  field force : (A : Set) → {j : Size< i} → S j
open S
f : ∀ i → S i
f i .force A {j} = f j
|}
        ));
  it "should not see a size variable below a dot pattern" (fun () ->
      rejects ~options:unguarded
        (size ^ thunk
       ^ {|data D : Size → Set where
  c : D ∞
  d : ∀ {i} → D i
g : ∀ i → D i → S i
g .∞ c .force {j} = g j d
g i d .force {j} = g j d
|}
        )
        "termination checking failed for g-force";
      accepts ~options:unguarded
        (size ^ thunk
       ^ {|data D : Size → Set where
  d : ∀ {i} → D i
g : ∀ i → D i → S i
g i d .force {j} = g j d
|}
        ));
  it "should let a size successor cancel an increase" (fun () ->
      (* [j : Size< ↑ k] is below the pattern [↑ k], but only as large as
         [k]. *)
      accepts ~options:unguarded
        (successors ^ thunk
       ^ {|f : ∀ i → Nat i → S i
f .(↑ k) (zero {k}) .force {j} = f j (any j)
f .(↑ k) (suc {k} n) .force {j} = f k n
|}
        );
      rejects ~options:unguarded
        (successors ^ thunk
       ^ {|g : ∀ k → Nat (↑ k) → S (↑ k)
g k n .force {j} = g j (any (↑ j))
|})
        "termination checking failed for g-force");
  it "should look through INLINE functions given lambdas, types, and sorts"
    (fun () ->
      (* Agda 2.8.0 accepts each call once the INLINE function is unfolded. *)
      accepts
        {|app : (ℕ → ℕ) → ℕ → ℕ
app g x = g x
{-# INLINE app #-}
f : ℕ → ℕ
f zero = zero
f (suc n) = app (λ m → f m) n
cst : {A : Set} {B : Set₂} → A → B → A
cst a _ = a
{-# INLINE cst #-}
g : ℕ → ℕ
g zero = zero
g (suc n) = cst (g n) ((x : ℕ) → Set)
cst1 : {A : Set} {B : Set₁} → A → B → A
cst1 a _ = a
{-# INLINE cst1 #-}
h : ℕ → ℕ
h zero = zero
h (suc n) = cst1 (h n) (λ (X : Set) → X → X)
|};
      rejects
        {|app : (ℕ → ℕ) → ℕ → ℕ
app g x = g x
{-# INLINE app #-}
f : ℕ → ℕ
f zero = zero
f (suc n) = app (λ m → f (suc m)) n
|}
        "termination checking failed for f")
