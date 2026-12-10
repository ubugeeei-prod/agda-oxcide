open Test_support
open Source_cases

let mutual_blocks_declare_before_they_define () =
  accepts
    {|
mutual
  even : ℕ → Bool
  even zero = true
  even (suc n) = odd n
  odd : ℕ → Bool
  odd zero = false
  odd (suc n) = even n
a : even 10 ≡ true
a = refl
|};
  accepts
    {|
mutual
  data Tree : Set where
    node : Forest → Tree
  data Forest : Set where
    nil : Forest
    cons : Tree → Forest → Forest
|};
  rejects "mutual\n  f : ℕ → ℕ\n  g : ℕ → ℕ\n  g n = f n\n"
    "missing definition of f";
  (* Signatures themselves are still read in order. *)
  rejects "mutual\n  f : ℕ → T\n  f n = n\n  T : Set\n  T = ℕ\n"
    "not in scope: T";
  rejects
    "mutual\n\
    \  loop : ℕ → ℕ\n\
    \  loop n = spin n\n\
    \  spin : ℕ → ℕ\n\
    \  spin n = loop n\n"
    "termination checking failed"

let modules_qualify_and_parameterise_their_contents () =
  accepts
    {|
module Outer where
  module Inner where
    x : ℕ
    x = 1
  y : ℕ
  y = Inner.x
a : Outer.Inner.x + Outer.y ≡ 2
a = refl
open Outer
open Inner
b : x + y ≡ 2
b = refl
module With (n : ℕ) where
  add : ℕ → ℕ
  add m = m + n
c : With.add 2 3 ≡ 5
c = refl
|};
  rejects "module M where\n  x : ℕ\n  x = 1\ny : ℕ\ny = x\n" "not in scope: x";
  rejects "open Missing\n" "no module Missing in scope";
  rejects "module M where\n  x : ℕ\ny : ℕ\ny = 0\n" "missing definition of x"

let a_module_can_be_given_another_name () =
  let m =
    "module M where\n\
    \  x : ℕ\n\
    \  x = 1\n\
    \  y : ℕ\n\
    \  y = 2\n\
    \  module Inner where\n\
    \    z : ℕ\n\
    \    z = 3\n"
  in
  accepts
    (m
   ^ {|
module N = M renaming (x to one) hiding (y)
a : N.one ≡ 1
a = refl
b : N.Inner.z ≡ 3
b = refl
open module O = M using (y)
c : y + O.y ≡ 4
c = refl
module P = M.Inner
d : P.z ≡ 3
d = refl
|}
    );
  rejects (m ^ "module N = M hiding (y)\na : ℕ\na = N.y\n") "not in scope: N.y";
  rejects (m ^ "module N = Missing\n") "no module Missing in scope";
  (* A new module cannot take parameters of its own that way. *)
  rejects "module M (n : ℕ) where\n  x : ℕ\n  x = n\nmodule N (k : ℕ) = M k\n"
    "unsupported: a module with parameters of its own made by application"

let module_parameters_are_generalized () =
  let variables =
    "open import Agda.Primitive using (Level)\n\
     variable\n\
    \  a : Level\n\
    \  A : Set a\n"
  in
  (* The variables a parameter's type mentions become hidden parameters of
     the module, and of everything in it. *)
  accepts
    (variables
   ^ {|
module _ (f : A → A) where
  twice : A → A
  twice x = f (f x)
  thrice : A → A
  thrice x = f (twice x)
t : twice suc 0 ≡ 2
t = refl
module Named (x : A) where
  self : A
  self = x
u : Named.self 3 ≡ 3
u = refl
v : Named.self {A = ℕ} 4 ≡ 4
v = refl
|}
    );
  (* The variables stand before every written parameter, in the order they
     are first used. *)
  accepts
    (variables
   ^ {|
open import Agda.Primitive using (_⊔_; lzero)
variable
  b : Level
data P (A : Set a) (B : Set b) : Set (a ⊔ b) where
  mk : A → B → P A B
t : Set
t = P {lzero} {lzero} ℕ Bool
u : P ℕ Bool
u = mk {lzero} {lzero} {ℕ} {Bool} 1 true
module M (A : Set a) (B : Set b) where
  first : A → B → A
  first x y = x
v : M.first {lzero} {lzero} ℕ Bool 1 true ≡ 1
v = refl
record R (A : Set a) (B : Set b) : Set (a ⊔ b) where
  constructor both
  field
    x : A
    y : B
w : R {lzero} {lzero} ℕ Bool
w = both 1 true
|}
    );
  rejects
    (variables
   ^ {|
open import Agda.Primitive using (_⊔_; lzero)
variable
  b : Level
module M (A : Set a) (B : Set b) where
  first : A → B → A
  first x y = x
v : ℕ
v = M.first {lzero} ℕ {lzero} Bool 1 true
|}
    )
    "unexpected hidden argument";
  (* A name that an earlier parameter binds is that parameter. *)
  accepts
    (variables
   ^ {|
data Q (A : Set) (x : A) : Set where
  q : Q A x
s : Q ℕ 3
s = q
|});
  (* Inside the module the variable is that parameter, not a new one. *)
  rejects
    (variables
   ^ {|
module _ (x : A) where
  other : A → ℕ
  other y = 0
bad : other 1 true ≡ 0
bad = refl
|}
    )
    "!=<";
  (* The same holds for the parameters of a datatype or a record: the
     variables come first, hidden, and the written names keep their places. *)
  accepts
    (variables
   ^ {|
data Box (x : A) : Set where
  box : Box x
b : Box 3
b = box
record Wrap (A : Set a) : Set a where
  constructor wrap
  field
    unwrap : A
open Wrap
w : unwrap (wrap 5) ≡ 5
w = refl
data Later (A : Set a) : Set a
data Later A where
  now : A → Later A
l : Later ℕ
l = now 1
|}
    )

let a_module_may_be_opened_in_a_telescope () =
  let definitions =
    {|
module Definitions (A : Set) (x : A) where
  Self : Set
  Self = x ≡ x
  twice : A → A
  twice y = y
|}
  in
  (* What it brings into scope is known to the parameters after it and to
     the body, *)
  accepts
    (definitions
   ^ {|
module Use (A : Set) (x : A) (open Definitions A x) (p : Self) where
  it : Self
  it = p
  again : A
  again = twice x
t : Use.it ℕ 3 refl ≡ refl
t = refl
u : Use.again ℕ 3 refl ≡ 3
u = refl
|}
    );
  (* and is not among what the module exports. *)
  rejects
    (definitions
   ^ {|
module Use (A : Set) (x : A) (open Definitions A x) (p : Self) where
  it : Self
  it = p
leak : Set
leak = Use.Self ℕ 3 refl
|}
    )
    "not in scope: Use.Self";
  rejects "f : (open M) → ℕ\nf = 0\n" "expected"

let private_names_stay_inside_their_module () =
  accepts
    {|
module M where
  private
    hidden : ℕ
    hidden = 1
  shown : ℕ
  shown = hidden
a : M.shown ≡ 1
a = refl
|};
  rejects
    {|
module M where
  private
    hidden : ℕ
    hidden = 1
a : ℕ
a = M.hidden
|}
    "not in scope"

let a_definition_cannot_reuse_the_name_of_a_bound_variable () =
  rejects "f : ℕ → ℕ\nf n = n\n  where\n  n : ℕ\n  n = 7\n"
    "duplicate definition of n";
  rejects "f : ℕ → ℕ\nf n = m\n  where\n  m = n\n  n = 7\n"
    "duplicate definition of n";
  rejects "module M (n : ℕ) where\n  n : ℕ\n  n = 7\n"
    "duplicate definition of n";
  rejects "f : ℕ → ℕ\nf n = 0\n  where\n  data D : Set where\n    n : D\n"
    "duplicate definition of n";
  rejects
    "f : ℕ → ℕ\nf n = 0\n  where\n  module L where\n    n : ℕ\n    n = 7\n"
    "duplicate definition of n";
  rejects "f : ℕ → ℕ\nf n = 0\n  where\n  private\n    n : ℕ\n    n = 7\n"
    "duplicate definition of n";
  (* A hidden argument that the clause does not bind is not a variable. *)
  accepts "f : {n : ℕ} → ℕ → ℕ\nf m = n\n  where\n  n : ℕ\n  n = m\n"

let duplicate_signatures_are_rejected () =
  rejects "data D : Set\ndata D : Set where\n  c : D\n"
    "duplicate definition of D";
  rejects "record R : Set\nrecord R : Set where\n  field\n    n : ℕ\n"
    "duplicate definition of R";
  accepts "data D : Set\ndata D where\n  c : D\n";
  accepts "record R : Set\nrecord R where\n  field\n    n : ℕ\n"

let sigma =
  "open import Agda.Builtin.Sigma using (Σ; _,_)\n\
   infix 2 Σ-syntax\n\
   Σ-syntax : (A : Set) → (A → Set) → Set\n\
   Σ-syntax = Σ\n\
   syntax Σ-syntax A (λ x → B) = Σ[ x ∈ A ] B\n"

let a_syntax_declaration_gives_a_name_a_notation () =
  (* A hole that the declaration puts under a λ binds its name in the hole
     it is bound in. *)
  accepts
    (sigma
   ^ {|
two : Σ[ n ∈ ℕ ] n ≡ 2
two = 2 , refl
nested : Σ[ m ∈ ℕ ] Σ[ n ∈ ℕ ] m + n ≡ 3
nested = 1 , 2 , refl
_×_ : Set → Set → Set
A × B = Σ[ x ∈ A ] B
|}
    );
  rejects (sigma ^ "bad : Σ[ n ∈ ℕ ] n ≡ 2\nbad = 3 , refl\n") "!=<";
  (* The bound name is not in scope in the other holes. *)
  rejects (sigma ^ "bad : Set\nbad = Σ[ n ∈ n ≡ 2 ] ℕ\n") "not in scope: n";
  rejects (sigma ^ "bad : Set\nbad = Σ[ 1 + 1 ∈ ℕ ] ℕ\n") "a name is expected";
  (* Holes may stand outside the parts, and the notation has the fixity of
     its name. *)
  accepts
    {|
trans : {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q
infixr 2 step
step : {A : Set} (x : A) {y z : A} → y ≡ z → x ≡ y → x ≡ z
step x q p = trans p q
syntax step x q p = x ≡⟨ p ⟩ q
infix 3 _∎
_∎ : {A : Set} (x : A) → x ≡ x
x ∎ = refl
chain : 1 + 1 ≡ 2
chain = 1 + 1 ≡⟨ refl ⟩ 2 ≡⟨ refl ⟩ 2 ∎
|}

let a_notation_must_fit_its_name () =
  let declared notation = "f : ℕ → ℕ → ℕ\nf m n = m + n\n" ^ notation ^ "\n" in
  accepts (declared "syntax f m n = m ⊞ n" ^ "a : 1 ⊞ 2 ≡ 3\na = refl\n");
  (* The holes are filled in the order of the name's arguments, not in the
     order of the notation. *)
  accepts
    ("g : ℕ → List ℕ → List ℕ\ng n xs = n ∷ xs\nsyntax g n xs = xs ◂ n\n"
   ^ "a : ([] ◂ 1) ≡ 1 ∷ []\na = refl\n");
  rejects (declared "syntax h m n = m ⊞ n") "not in scope: h";
  rejects
    (declared "syntax f m n = m ⊞")
    "the notation does not mention this hole";
  rejects (declared "syntax f m n = m ⊞ n ⊞ m") "this hole occurs twice";
  rejects (declared "syntax f m m = m ⊞ m") "this name is used for two holes";
  rejects (declared "syntax f m n = m n") "a notation needs a name part";
  rejects (declared "syntax f m n = m ⊞ ⊞ n") "two name parts in a row"

let a_notation_is_imported_with_its_name () =
  let library =
    ( "Lib",
      "module Lib where\n\
       open import Agda.Builtin.Nat using (_+_) renaming (Nat to ℕ)\n\
       infixl 6 plus\n\
       plus : ℕ → ℕ → ℕ\n\
       plus m n = m + n\n\
       syntax plus m n = m ⊞ n\n\
       other : ℕ\n\
       other = 0\n" )
  in
  let modules = [ library ] in
  accepts ~modules "open import Lib\na : 1 ⊞ 2 ⊞ 3 ≡ 6\na = refl\n";
  accepts ~modules "open import Lib using (plus)\na : 1 ⊞ 2 ≡ 3\na = refl\n";
  accepts ~modules
    "open import Lib renaming (plus to add)\na : 1 ⊞ 2 ≡ 3\na = refl\n";
  rejects ~modules "open import Lib using (other)\na : ℕ\na = 1 ⊞ 2\n"
    "is not a function type";
  rejects ~modules "open import Lib hiding (plus)\na : ℕ\na = 1 ⊞ 2\n"
    "is not a function type"

let fixities_apply_to_the_whole_block () =
  accepts
    {|
a : ℕ
a = 1 ⊕ 2 ⊕ 3
  where
  infixl 6 _⊕_
  _⊕_ : ℕ → ℕ → ℕ
  m ⊕ n = m + n
six : a ≡ 6
six = refl
|};
  accepts
    {|
module M where
  infixr 5 _∙_
  _∙_ : ℕ → ℕ → ℕ
  m ∙ n = m + n
open M
b : 1 ∙ 2 ∙ 3 ≡ 6
b = refl
|}

let blocks_accept_only_what_belongs_in_them () =
  rejects "postulate\n  x : ℕ\n  x = 0\n"
    "only type signatures can be postulated";
  rejects "variable\n  x = 0\n"
    "only type signatures can declare generalizable variables";
  rejects "field\n  x : ℕ\n" "a field block belongs in a record declaration";
  rejects "{x} : ℕ\n" "only record fields can be declared hidden"

let unsupported_declarations_are_named () =
  rejects "abstract\n  x : ℕ\n  x = 0\n"
    "unsupported: abstract and opaque blocks";
  rejects "instance\n  x : ℕ\n  x = 0\n" "unsupported: instance declarations";
  rejects ".x : ℕ\n.x = 0\n" "unsupported"

let () =
  run "declarations"
    [
      case "mutual blocks declare before they define"
        mutual_blocks_declare_before_they_define;
      case "modules qualify and parameterise their contents"
        modules_qualify_and_parameterise_their_contents;
      case "a module can be given another name"
        a_module_can_be_given_another_name;
      case "module parameters are generalized" module_parameters_are_generalized;
      case "a module may be opened in a telescope"
        a_module_may_be_opened_in_a_telescope;
      case "private names stay inside their module"
        private_names_stay_inside_their_module;
      case "a definition cannot reuse the name of a bound variable"
        a_definition_cannot_reuse_the_name_of_a_bound_variable;
      case "duplicate signatures are rejected" duplicate_signatures_are_rejected;
      case "a syntax declaration gives a name a notation"
        a_syntax_declaration_gives_a_name_a_notation;
      case "a notation must fit its name" a_notation_must_fit_its_name;
      case "a notation is imported with its name"
        a_notation_is_imported_with_its_name;
      case "fixities apply to the whole block" fixities_apply_to_the_whole_block;
      case "blocks accept only what belongs in them"
        blocks_accept_only_what_belongs_in_them;
      case "unsupported declarations are named"
        unsupported_declarations_are_named;
    ]
