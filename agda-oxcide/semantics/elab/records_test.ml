let describe = Test.describe

open Source_cases

let pair =
  {|
record Pair (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B
open Pair
|}

let fields_must_fit_the_record's_universe () =
  rejects "record R : Set where\n  field\n    T : Set\n"
    "a field does not fit in the universe of its record";
  accepts "record R : Set₁ where\n  field\n    T : Set\n    x : T\n";
  rejects "record R : ℕ → Set where\n  field\n    n : ℕ\n"
    "a record type cannot have indices"

let declarations_after_the_fields_belong_to_the_record's_module () =
  (* They are functions of a value of the record, in which a field is that
     value's projection. *)
  accepts
    {|
open import Agda.Primitive using (Level; _⊔_; lsuc; lzero)
record RawSetoid (a ℓ : Level) : Set (lsuc (a ⊔ ℓ)) where
  infix 4 _≈_
  field
    Carrier : Set a
    _≈_ : Carrier → Carrier → Set ℓ
  infix 4 _≉_
  _≉_ : Carrier → Carrier → Set ℓ
  x ≉ y = x ≈ y → ⊥
  twice : (Carrier → Carrier) → Carrier → Carrier
  twice f x = f (f x)
nat : RawSetoid lzero lzero
nat = record { Carrier = ℕ ; _≈_ = _≡_ }
a : RawSetoid._≉_ nat 1 2
a ()
b : RawSetoid.twice nat suc 0 ≡ 2
b = refl
open RawSetoid
c : twice nat suc 3 ≡ 5
c = refl
d : ∀ {a ℓ} (S : RawSetoid a ℓ) → Carrier S → Carrier S → Set ℓ
d S = _≉_ S
|};
  (* The record's parameters are hidden arguments of them, as of the
     projections; private names stay inside; modules nest. *)
  accepts
    (pair
   ^ {|
record Triple (A : Set) : Set where
  field
    one two three : A
  first : A
  first = one
  private
    hidden : A
    hidden = two
  second : A
  second = hidden
  module Last where
    third : A
    third = three
  open Last public
t : Triple ℕ
t = record { one = 1 ; two = 2 ; three = 3 }
a : Triple.second t ≡ 2
a = refl
b : Triple.first {ℕ} t ≡ 1
b = refl
c : Triple.Last.third t ≡ 3
c = refl
d : Triple.third t ≡ 3
d = refl
|}
    );
  rejects
    {|
record R : Set where
  field
    n : ℕ
  private
    hidden : ℕ
    hidden = n
x : R → ℕ
x = R.hidden
|}
    "not in scope: R.hidden";
  (* A record inside a module with parameters takes them too. *)
  accepts
    {|
module M (k : ℕ) where
  record R : Set where
    field
      n : ℕ
    plus : ℕ
    plus = n + k
r : M.R 5
r = record { n = 1 }
a : M.R.plus r ≡ 6
a = refl
b : M.R.plus {5} r ≡ 6
b = refl
|}

let a_field's_type_is_generalized_like_a_signature () =
  let variables =
    {|
open import Agda.Primitive using (Level; lzero; lsuc; _⊔_)
variable
  ℓ ℓ′ : Level
  A B : Set ℓ
  x y : A
|}
  in
  accepts
    (variables
   ^ {|
record RawFunctor (F : Set ℓ → Set ℓ′) : Set (lsuc ℓ ⊔ ℓ′) where
  field
    _<$>_ : (A → B) → F A → F B
  ignore : A → F B → F A
  ignore v w = (λ _ → v) <$> w
data Maybe (A : Set) : Set where
  nothing : Maybe A
  just : A → Maybe A
map : {A B : Set} → (A → B) → Maybe A → Maybe B
map f nothing = nothing
map f (just v) = just (f v)
functor : RawFunctor Maybe
functor = record { _<$>_ = map }
t : RawFunctor._<$>_ functor suc (just 1) ≡ just 2
t = refl
record Sub (R : ℕ → ℕ → Set) : Set₁ where
  field
    IsS : R x y → Set
    pick : ∀ (r : R x y) → IsS r → ℕ
|}
    );
  (* The hidden arguments count towards the field's universe. *)
  rejects
    (variables ^ "record Bad : Set where\n  field\n    f : A → A\n")
    "a field does not fit in the universe of its record"

let () =
  describe "records" @@ fun it ->
  it "should erase fields declared with @0" (fun () ->
      let options = "{-# OPTIONS --erasure #-}\n" in
      let record =
        "record R : Set where\n  constructor mk\n  field @0 x : ℕ\n"
      in
      accepts ~options (record ^ "make : (@0 n : ℕ) → R\nmake n = mk n\n");
      rejects ~options
        (record ^ "f : R → ℕ\nf (mk y) = y\n")
        "[VariableIsErased]";
      rejects ~options
        (record ^ "f : R → ℕ\nf r = R.x r\n")
        "[DefinitionIsErased]";
      rejects ~options
        (record ^ "open R\n\nf : R → ℕ\nf r = r .x\n")
        "[DefinitionIsErased]");
  it "should check wide record assignments in declaration order" (fun () ->
      let names = List.init 40 (Printf.sprintf "f%02d") in
      let declarations =
        List.map (fun name -> "    " ^ name ^ " : ℕ\n") names
      in
      let prefix =
        "record Wide : Set where\n  field\n" ^ String.concat "" declarations
      in
      let assignments = List.rev_map (fun name -> name ^ " = 0") names in
      let record extra =
        prefix ^ "value : Wide\nvalue = record { "
        ^ String.concat " ; " (assignments @ extra)
        ^ " }\n"
      in
      accepts (record [] ^ "computed : Wide.f00 value ≡ 0\ncomputed = refl\n");
      rejects (record [ "f00 = 1" ]) "duplicate record field: f00";
      rejects
        (record [ "bogus = 1"; "missing = 2" ])
        "not a field of this record: bogus");
  it "should fill record fields from applied modules" (fun () ->
      let prefix =
        {|
record Package : Set₁ where
  field
    Carrier : Set
    item : Carrier

module Numbers (n : ℕ) where
  Carrier : Set
  Carrier = ℕ
  item : Carrier
  item = n
|}
      in
      accepts
        (prefix
       ^ {|
from-module : Package
from-module = record { Numbers 4 }

overridden : Package
overridden = record { Numbers 4 ; item = 7 }

selected : Package
selected = record { Numbers 4 using (Carrier) ; item = 8 }

supplied : Package.item from-module ≡ 4
supplied = refl

override : Package.item overridden ≡ 7
override = refl

selection : Package.item selected ≡ 8
selection = refl
|}
        );
      rejects
        (prefix ^ "bad : Package\nbad = record { Numbers 4 ; Numbers 5 }\n")
        "ambiguous record field from modules";
      rejects
        (prefix ^ "bad : Package\nbad = record { Numbers 4 ; item = true }\n")
        "Bool !=< Nat";
      rejects
        (prefix ^ "bad : Package\nbad = record { Numbers 4 ; item = item }\n")
        "not in scope: item");
  it "should project a qualified field at its applied module's type" (fun () ->
      let source =
        {|
module M (A : Set) where
  record R (n : ℕ) : Set where
    constructor mk
    field key : A
  open R public

module Numbers = M ℕ
module Flags = M Bool
|}
      in
      accepts
        (source
       ^ {|
get : Numbers.R 0 → ℕ
get r = r .Numbers.key

example : get (M.mk 7) ≡ 7
example = refl
|}
        );
      rejects
        (source ^ {|
wrong : Flags.R 0 → ℕ
wrong r = r .Numbers.key
|})
        "R Bool 0 !=< R Nat");
  it "should ensure that fields become projections" (fun () ->
      accepts
        (pair
       ^ {|
p : Pair ℕ Bool
p = 1 , true
a : fst p ≡ 1
a = refl
b : Pair.snd p ≡ true
b = refl
swap : ∀ {A B} → Pair A B → Pair B A
swap q = snd q , fst q
c : fst (swap p) ≡ true
c = refl
|}
        );
      (* Projections are not in scope until the record module is opened. *)
      rejects
        {|
record R : Set where
  field
    n : ℕ
x : R → ℕ
x r = n r
|}
        "not in scope: n");
  it "should ensure that records have eta" (fun () ->
      accepts
        (pair
       ^ {|
η : ∀ {A B} (p : Pair A B) → p ≡ (fst p , snd p)
η p = refl
record Unit : Set where
  constructor tt
one : (u : Unit) → u ≡ tt
one u = refl
|}
        );
      (* A datatype with one constructor has no eta. *)
      rejects
        {|
data Unit : Set where
  tt : Unit
one : (u v : Unit) → u ≡ v
one u v = refl
|}
        "!=<";
      rejects
        {|
record Box : Set where
  no-eta-equality
  constructor box
  field
    out : ℕ
open Box
η : (b : Box) → b ≡ box (out b)
η b = refl
|}
        "!=<");
  it "should ensure that later fields may depend on earlier ones" (fun () ->
      accepts
        {|
record Σ (A : Set) (B : A → Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B fst
open Σ
p : Σ ℕ (λ n → n ≡ 2)
p = 2 , refl
a : fst p ≡ 2
a = refl
q : Σ ℕ (λ n → n ≡ 2)
q = record { fst = 2 ; snd = refl }
|});
  it "should use field fixities in later field signatures" (fun () ->
      accepts
        {|
record Category : Set₁ where
  infix 4 _≈_
  infixr 9 _∘_
  field
    _≈_ : ℕ → ℕ → Set
    _∘_ : ℕ → ℕ → ℕ
  field
    assoc : (h g f : ℕ) → (h ∘ g) ∘ f ≈ h ∘ (g ∘ f)
|});
  it "should keep differently associated fields in their own records" (fun () ->
      let left =
        {|
record Left : Set where
  infixl 5 _∘_
  field
    _∘_ : ℕ → ℕ → ℕ
    law : (a b c : ℕ) → a ∘ b ∘ c ≡ (a ∘ b) ∘ c
|}
      in
      let right =
        {|
record Right : Set where
  infixr 8 _∘_
  field
    _∘_ : ℕ → ℕ → ℕ
    law : (a b c : ℕ) → a ∘ b ∘ c ≡ a ∘ (b ∘ c)
|}
      in
      accepts
        (left ^ right
       ^ {|
left : Left
left = record { _∘_ = _+_ ; law = λ a b c → refl }

right : Right
right = record { _∘_ = _+_ ; law = λ a b c → refl }
|}
        );
      rejects (left ^ "open Left\n" ^ right) "different precedence levels");
  it "should use default fixity for a binder that shadows a field" (fun () ->
      rejects
        {|
record Shadow : Set where
  infixr 9 _∘_
  field
    _∘_ : ℕ → ℕ → ℕ
    law : (_∘_ : ℕ → ℕ → ℕ) (a b c : ℕ) →
          a ∘ b ∘ c ≡ a ∘ (b ∘ c)
|}
        "could not parse this operator application");
  it "should ensure that record constructors are patterns" (fun () ->
      accepts
        (pair
       ^ {|
add : Pair ℕ ℕ → ℕ
add (m , n) = m + n
a : add (1 , 2) ≡ 3
a = refl
|}
        ));
  it "should ensure that fields must fit the record's universe"
    fields_must_fit_the_record's_universe;
  it
    "should ensure that declarations after the fields belong to the record's \
     module"
    declarations_after_the_fields_belong_to_the_record's_module;
  it "should ensure that declarations may stand between the fields" (fun () ->
      let defs =
        "module Defs (A : Set) where\n  Op : Set\n  Op = A → A → A\n"
      in
      (* A later field may use what stands before it, and so may the rest of
     the record's module, which also holds a definition given there. *)
      accepts
        (defs
       ^ {|
record Magma : Set₁ where
  field
    Carrier : Set
  open Defs Carrier
  Unary : Set
  Unary = Carrier → Carrier
  field
    _∙_ : Op
    inv : Unary
  twice : Unary
  twice x = x ∙ x
nat : Magma
nat = record { Carrier = ℕ ; _∙_ = _+_ ; inv = suc }
a : Magma.twice nat 2 ≡ 4
a = refl
b : Magma.Unary nat ≡ (ℕ → ℕ)
b = refl
c : Magma.inv nat 1 ≡ 2
c = refl
|}
        );
      (* A module may be named there, a definition may take arguments and may
     be private, *)
      accepts
        (defs
       ^ {|
record R : Set₁ where
  field
    A : Set
  module D = Defs A
  private
    id′ : A → A
    id′ y = y
  same = id′
  field
    op : D.Op
    x : A
  y : A
  y = same (op x x)
r : R
r = record { A = ℕ ; op = _+_ ; x = 2 }
t : R.y r ≡ 4
t = refl
|}
        );
      (* bind hidden variables, *)
      accepts
        {|
record R : Set₁ where
  field
    F : ℕ → Set
    f : ∀ {n} → F n
  private
    g : ∀ {n} → F n
    g {n} = f {n}
  field
    p : g {0} ≡ f
|};
      (* What a module opened there holds is not the record's, *)
      rejects
        (defs
       ^ {|
record Magma : Set₁ where
  field
    Carrier : Set
  open Defs Carrier
  field
    _∙_ : Op
x : Magma → Set
x m = Magma.Op m
|}
        )
        "not in scope: Magma.Op";
      (* and nothing but these may stand before the last field. *)
      let refused declaration =
        rejects
          ("record R : Set₁ where\n  field\n    A : Set\n" ^ declaration
         ^ "  field\n    x : A\n")
          "this declaration cannot stand before the last field of a record"
      in
      refused "  data D : Set where\n    d : D\n";
      refused "  f : ℕ → ℕ\n  f zero = zero\n  f (suc n) = n\n";
      refused "  postulate\n    p : A\n";
      refused "  B : Set\n  B = A\n    where\n    C = A\n";
      refused "  B : {n : ℕ} → Set\n  B {zero} = A\n  B {suc n} = A\n");
  it "should ensure that a field takes a name that is free" (fun () ->
      rejects "record R (A : Set) : Set where\n  field\n    A : ℕ\n"
        "duplicate definition of A";
      rejects "record R : Set where\n  field\n    a : ℕ\n    a : ℕ\n"
        "duplicate definition of a";
      rejects "record R : Set where\n  field\n    a : ℕ\n  a : ℕ\n  a = 0\n"
        "duplicate definition of a";
      rejects "record R : Set where\n  field\n    refl : ℕ\n"
        "duplicate definition of refl";
      (* Records may share a field name, also where one of them is open. *)
      accepts
        {|
record R : Set where
  field
    a : ℕ
open R
record S : Set where
  field
    a : ℕ
|});
  it "should ensure that a field's type is generalized like a signature"
    a_field's_type_is_generalized_like_a_signature;
  it "should ensure that a variable of the record's sort is a parameter"
    (fun () ->
      (* A record has no indices, so a generalizable variable that only its
         sort mentions becomes a hidden parameter, with or without others. *)
      accepts
        {|
open import Agda.Primitive using (Level; lzero; lsuc; _⊔_)
variable
  ℓ ℓ′ : Level

record Box : Set (lsuc ℓ) where
  field
    A : Set ℓ

b : Box {lzero}
b = record { A = ℕ }

record Tagged (A : Set ℓ) : Set (ℓ ⊔ lsuc ℓ′) where
  field
    Tag : Set ℓ′
    value : A

t : Tagged {ℓ′ = lzero} ℕ
t = record { Tag = ℕ ; value = 0 }

e : Box.A b ≡ ℕ
e = refl
|});
  it "should ensure that a parameter's variables are its own" (fun () ->
      (* [g] has a type of its own, [Y → X] here, as in a signature. *)
      accepts
        {|
Inverse : {X Y : Set} → (X → Y) → (Y → X) → Set
Inverse {X} f g = (x : X) → g (f x) ≡ x

variable
  X Y : Set
  f g : X → Y

record Inv {f : X → Y} (r : Inverse f g) : Set where
  field
    back : Y → X

id : {A : Set} → A → A
id a = a

i : Inv {X = Bool} {Y = Bool} {g = id} {f = id} (λ x → refl)
i = record { back = λ x → x }
|});
  it "should type a parameter written without a type from the fields" (fun () ->
      accepts
        {|
record Holder (A : Set) a : Set where
  field
    get : A
    same : get ≡ a
h : Holder ℕ 3
h = record { get = 3 ; same = refl }
|};
      rejects "record Loose a : Set₁ where\n  field\n    x : Set\n" "unsolved");
  it "should ensure that the constructor is not in scope inside its record"
    (fun () ->
      rejects
        {|
record Pair′ (A B : Set) : Set where
  constructor _,′_
  field
    fst′ : A
    snd′ : B
  swap : Pair′ B A
  swap = snd′ ,′ fst′
|}
        "is not a function type, but it is applied";
      accepts
        {|
record Pair′ (A B : Set) : Set where
  constructor _,′_
  field
    fst′ : A
    snd′ : B
  swap : Pair′ B A
  swap = record { fst′ = snd′ ; snd′ = fst′ }
a : Pair′.swap (1 ,′ true) ≡ (true ,′ 1)
a = refl
|});
  it "should ensure that a coinductive record has no eta" (fun () ->
      let loop =
        "record Loop : Set where\n\
        \  coinductive\n\
        \  eta-equality\n\
        \  constructor delay\n\
        \  field\n\
        \    force : Loop\n\
         open Loop\n"
      in
      (* Agda ignores the directive, with a warning. *)
      rejects
        (loop ^ "eta : (l : Loop) → l ≡ delay (force l)\neta l = refl\n")
        "!=";
      accepts
        (loop
       ^ "{-# ETA Loop #-}\n\
          eta : (l : Loop) → l ≡ delay (force l)\n\
          eta l = refl\n");
      rejects ~options:"{-# OPTIONS --safe #-}\n"
        (loop ^ "{-# ETA Loop #-}\n")
        "Cannot use ETA pragma with safe flag.");
  it "should name a record's constructor as R.constructor" (fun () ->
      (* Pinned Agda 2.8.0 accepts the expressions and the bare pattern, and
         cannot parse the applied pattern. *)
      let records =
        "record Named : Set where\n\
        \  constructor mk\n\
        \  field\n\
        \    x : ℕ\n\
         record Anon : Set where\n\
        \  field\n\
        \    y : ℕ\n"
      in
      accepts
        (records
       ^ "n : Named\n\
          n = Named.constructor 1\n\
          a : Anon\n\
          a = Anon.constructor 2\n\
          same : Anon.constructor 2 ≡ record { y = 2 }\n\
          same = refl\n");
      rejects
        (records ^ "get : Anon → ℕ\nget (Anon.constructor k) = k\n")
        "could not parse the left-hand side";
      rejects
        (records ^ "get : Anon → ℕ\nget Anon.constructor = 0\n")
        "too few arguments in a constructor pattern");
  it "should ensure that unsupported record features are named" (fun () ->
      rejects "record R where\n  field\n    n : ℕ\n"
        "the record R has no signature";
      rejects "record R : Set\nx : ℕ\nx = 0\n" "missing definition of R")
