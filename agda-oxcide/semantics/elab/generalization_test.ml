let describe = Test.describe

open Source_cases

let () =
  describe "generalization" @@ fun it ->
  let levels =
    {|
open import Agda.Primitive using (Level; lzero; lsuc; _⊔_)
variable
  a b : Level
  A B : Set a
  x y : A
|}
  in

  let the_variables_in_a_variable's_type_are_its_own () =
    (* [A] and [B] each have a level, in that order before them. *)
    accepts
      (levels
     ^ {|
conv : (A → B) → A → B
conv f z = f z
t : (Set → ℕ) → Set → ℕ
t = conv
u : (Set → ℕ) → Set → ℕ
u = conv {lsuc lzero} {Set} {lzero} {ℕ}
|}
      );
    rejects
      (levels
     ^ {|
conv : (A → B) → A → B
conv f z = f z
u : (Set → ℕ) → Set → ℕ
u = conv {lsuc lzero} {lzero} {Set} {ℕ}
|}
      )
      "Level !=< Set₁";
    (* Where the signature makes two of them equal they are one argument. *)
    accepts
      (levels
     ^ {|
same : x ≡ y → y ≡ x
same refl = refl
t : 1 ≡ 1
t = same {lzero} {ℕ} {1} {1} refl
|}
      );
    (* A level that the signature names is another one than the level of a
     variable's type, *)
    accepts
      (levels
     ^ {|
both : (A → Set a) → A → Set a
both P z = P z
t : (ℕ → Set₁) → ℕ → Set₁
t = both
|}
      );
    rejects
      (levels ^ "pair : A → B → Set (a ⊔ b)\npair {A = A} {B = B} _ _ = A → B\n")
      "Set (A.a ⊔ B.a) !=< Set (a ⊔ b)";
    (* and the level of a variable's type has no name to give it by. *)
    rejects
      (levels ^ "lvl : A → Level\nlvl {a = ℓ} _ = ℓ\n")
      "unexpected hidden argument pattern";
    (* Binders of the signature may be typed by the variables. *)
    accepts
      (levels
     ^ {|
cong-app : ∀ {A : Set a} {B : A → Set b} {f g : (x : A) → B x} →
           f ≡ g → (x : A) → f x ≡ g x
cong-app refl x = refl
|}
      )
  in

  let a_level_left_open_by_a_variable's_type_is_generalized_too () =
    accepts
      {|
open import Agda.Primitive using (Level; lzero; lsuc)
variable
  Whatever : Set _
elim : ⊥ → Whatever
elim ()
a : ⊥ → ℕ
a = elim
b : ⊥ → Set
b = elim
-- The level stands before the variable it belongs to.
c : ⊥ → Set₁
c = elim {lsuc (lsuc lzero)}
d : {x : Whatever} → x ≡ x
d = refl
|};
    (* A level that the type fixes is not a new argument. *)
    rejects
      {|
open import Agda.Primitive using (Level; lzero; lsuc)
variable
  Small : Set
elim : ⊥ → Small
elim ()
c : ⊥ → ℕ
c = elim {lzero}
|}
      "!=<"
  in

  let a_variable's_type_means_what_it_meant_where_it_was_declared () =
    (* [y : A] was declared with the generalizable [A]. Inside a module that
     has a parameter of that name, the type of [y] is still its own, and
     here it comes out as [B]. *)
    accepts
      (levels
     ^ {|
variable
  ℓ : Level
module Chain (R : A → B → Set ℓ) {S : A → B → Set ℓ}
  (reflexive : ∀ {p q} → R p q → S p q) where
  begin_ : R x y → S x y
  begin_ = reflexive
|}
      )
  in
  it "should keep the written name of a variable solved to a dependency"
    (fun () ->
      (* [q] comes first, so [m] is solved to the [m] made for [q]'s type;
         the argument is still named [m]. *)
      accepts
        {|
data Arrow : ℕ → ℕ → Set where
  arrow : ∀ m n → Arrow m n

variable
  m n : ℕ
  q : Arrow m n

pick : q ≡ arrow m n → ℕ
pick {m = m} _ = m

t : pick {q = arrow 2 3} refl ≡ 2
t = refl
|});
  it "should ensure that the variables in a variable's type are its own"
    the_variables_in_a_variable's_type_are_its_own;
  it
    "should ensure that a level left open by a variable's type is generalized \
     too"
    a_level_left_open_by_a_variable's_type_is_generalized_too;
  it "should generalize a proposition of a generalized level" (fun () ->
      (* Pinned Agda 2.8.0 accepts this module. *)
      accepts ~options:"{-# OPTIONS --prop #-}\n"
        {|
open import Agda.Primitive
variable
  ℓ : Level
  P : Prop ℓ
  A : Set ℓ
keep : P → A → A
keep p a = a
used : (Q : Prop) → Q → ℕ
used Q q = keep q 3
|});
  it "should move a later dependency before the variable that needs it"
    (fun () ->
      accepts
        {|
data Cell (n : ℕ) : Set where
  box : Cell n

variable
  A : Set
  x : A
  n : ℕ

swap : x ≡ box {n = n} → box {n = n} ≡ x
swap refl = refl

use : box {n = 0} ≡ box {n = 0}
use = swap {0} {box} refl
|});
  it
    "should ensure that a variable's type means what it meant where it was \
     declared"
    a_variable's_type_means_what_it_meant_where_it_was_declared;
  it "should ensure that a variable is an argument only where it is used"
    (fun () ->
      accepts
        {|
variable
  A : Set
  n : ℕ
-- One that the signature does not mention is no argument.
plain : ℕ → ℕ
plain m = m
a : plain 2 ≡ 2
a = refl
-- One mentioned twice is one argument.
twice : A → A → A
twice u v = u
b : twice {ℕ} 1 2 ≡ 1
b = refl
-- A postulate is generalized like a definition.
postulate
  axiom : n ≡ n
c : 3 ≡ 3
c = axiom
|};
      (* Outside a signature a variable is no value. *)
      rejects "variable\n  A : Set\nf : ℕ\nf = A\n" "generalizable variable");
  it "should capture the variable's declaring module parameters" (fun () ->
      accepts
        {|
module M (X : Set) where
  variable
    u : X

  module N (X : Set) where
    keep : (x : X) → u ≡ u
    keep x = refl

fromNat : M.N.keep ℕ Bool {u = 0} true ≡ refl
fromNat = refl
|};
      rejects
        {|
module M (X : Set) where
  variable
    u : X

  witness : X → X
  witness x = x

module N (X : Set) where
  open M ℕ using (u)

  proof : u ≡ u
  proof = refl
|}
        "a generalizable variable from a different module context");
  it "should generalize a record as one implicit argument" (fun () ->
      accepts
        {|
open import Agda.Primitive using (Level; lzero; lsuc; _⊔_)

record Order (a b : Level) : Set (lsuc (a ⊔ b)) where
  field
    carrier : Set a
    relation : Set b

private
  variable
    a b : Level
    R : Order a b

flipOrder : Order a b → Order a b
flipOrder r = r

module _ (O : Order a b) where
  record Low : Set a where
    field value : Order.carrier O
  record High : Set a where
    field value : Order.carrier O

convert : Low R → High (flipOrder R)
convert v = record { value = Low.value v }

example : Order lzero lzero
example = record { carrier = ℕ ; relation = Bool }

low : Low example
low = record { value = 2 }

preserves-value : High.value (convert low) ≡ 2
preserves-value = refl
|});
  it "should let a variable solve an earlier implicit argument" (fun () ->
      (* [Any X] makes the implicit [V] of [Any] before the variable [X]. The
         record [Value] has eta, but [V] must become [X]'s own record
         variable rather than a record of unrelated field metavariables. *)
      accepts
        {|
open import Agda.Primitive
record Value v : Set (lsuc v) where
  field family : Set v
postulate K : ∀ {v} → Value v → Set v
variable
  v : Level
  V : Value v
  X : K V
postulate Any : ∀ {v} {V : Value v} → K V → Set
f : Any X → Set₁
f x = Set
|});
  it "should generalize what a solved variable leaves open" (fun () ->
      (* [V] becomes [ℕ × V′] for the implicit [V′] of [Any], and [V′] is
         generalized with it. *)
      accepts
        {|
open import Agda.Primitive
open import Agda.Builtin.Sigma
_×_ : ∀ {a b} → Set a → Set b → Set (a ⊔ b)
A × B = Σ A (λ _ → B)
Pred : ∀ {a} → Set a → (ℓ : Level) → Set (a ⊔ lsuc ℓ)
Pred A ℓ = A → Set ℓ
_⊆_ : ∀ {a ℓ₁ ℓ₂} {A : Set a} → Pred A ℓ₁ → Pred A ℓ₂ → Set (a ⊔ ℓ₁ ⊔ ℓ₂)
P ⊆ Q = ∀ {x} → P x → Q x
data Any {v p} {V : Set v} (P : Pred (ℕ × V) p) : Pred V (v ⊔ p) where
  here : ∀ {x} → P (0 , x) → Any P x
variable
  v p q : Level
  V : Set v
  P : Pred V p
  Q : Pred V q
map : P ⊆ Q → Any P ⊆ Any Q
map f (here px) = here (f px)
lift : (ℕ × ℕ → Set) → ℕ → Set
lift R = Any R
flip : ∀ {n} → lift (λ x → snd x ≡ 1) n → lift (λ x → 1 ≡ snd x) n
flip = map λ e → sym e
  where
  sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
  sym refl = refl
|});
  it "should generalize variables mentioned only inside do notation" (fun () ->
      accepts
        {|
data Maybe (A : Set) : Set where
  nothing : Maybe A
  just : A → Maybe A
_>>=_ : {A B : Set} → Maybe A → (A → Maybe B) → Maybe B
nothing >>= f = nothing
just x >>= f = f x
_>>_ : {A B : Set} → Maybe A → Maybe B → Maybe B
m >> n = m >>= λ _ → n
variable
  m n : ℕ
bound : (do x ← just m ; just 1) ≡ just 1
bound = refl
sequenced : (do just n ; just 1) ≡ just 1
sequenced = refl
matched : (do (suc k) ← just (suc m) where zero → just 0
              just 1) ≡ just 1
matched = refl
lets : (do let k = 1
           just k) ≡ just 1
lets = refl
bound₃ : (do x ← just 3 ; just 1) ≡ just 1
bound₃ = bound {m = 3}
sequenced₂ : (do just 2 ; just 1) ≡ just 1
sequenced₂ = sequenced {n = 2}
matched₁ : (do (suc k) ← just 2 where zero → just 0
               just 1) ≡ just 1
matched₁ = matched {m = 1}
|});
  it "should generalize datatype parameters whose types use do notation"
    (fun () ->
      accepts
        {|
data Maybe (A : Set) : Set where
  nothing : Maybe A
  just : A → Maybe A
_>>=_ : {A B : Set} → Maybe A → (A → Maybe B) → Maybe B
nothing >>= f = nothing
just x >>= f = f x
_>>_ : {A B : Set} → Maybe A → Maybe B → Maybe B
m >> n = m >>= λ _ → n
variable
  m n : ℕ
data Bound (e : (do x ← just m ; just 1) ≡ just 1) : Set where
  mk : Bound e
data Then (e : (do just n ; just 1) ≡ just 1) : Set where
  mk : Then e
data Match (e : (do (suc k) ← just (suc m) where zero → just 0
                    just 1) ≡ just 1) : Set where
  mk : Match e
data Let (e : (do let k = m
                  just k) ≡ just m) : Set where
  mk : Let e
b : Bound {m = 2} refl
b = mk
t : Then {n = 2} refl
t = mk
c : Match {m = 2} refl
c = mk
l : Let {m = 2} refl
l = mk
|})
