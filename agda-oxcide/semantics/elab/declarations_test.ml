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
  (* A new module may take parameters of its own, which the arguments may
     mention; what it holds takes them first. *)
  accepts
    {|
module M (n : ℕ) where
  x : ℕ
  x = n
module N (k : ℕ) = M (suc k)
a : N.x 2 ≡ 3
a = refl
record R : Set where
  field
    get : ℕ
  next : ℕ
  next = suc get
module Again (r : R) = R r
b : Again.next (record { get = 1 }) ≡ 2
b = refl
|}

let opened_aliases_keep_the_original_qualified_names () =
  let definitions =
    {|
module M (n : ℕ) where
  value : ℕ
  value = n
  next : ℕ
  next = suc n

module Outer where
  open module Applied = M 2 public using () renaming (value to selected)
|}
  in
  accepts
    (definitions
   ^ {|
qualified : Outer.Applied.next ≡ 3
qualified = refl
original : Outer.Applied.value ≡ 2
original = refl
exported : Outer.selected ≡ 2
exported = refl
|}
    );
  rejects
    (definitions ^ "bad : ℕ\nbad = Outer.next\n")
    "not in scope: Outer.next";
  rejects
    (definitions ^ "bad : ℕ\nbad = Outer.Applied.selected\n")
    "not in scope: Outer.Applied.selected";
  accepts
    {|
module M (n : ℕ) where
  next : ℕ
  next = suc n

private
  open module Applied = M 4 using ()

local : Applied.next ≡ 5
local = refl
|}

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
  describe "declarations"
    [
      it "should ensure that mutual blocks declare before they define"
        mutual_blocks_declare_before_they_define;
      it "should ensure that modules qualify and parameterise their contents"
        modules_qualify_and_parameterise_their_contents;
      it "should ensure that a module can be given another name"
        a_module_can_be_given_another_name;
      it "should filter an opening without filtering its qualified alias"
        opened_aliases_keep_the_original_qualified_names;
      it "should ensure that a module may be opened in a telescope"
        a_module_may_be_opened_in_a_telescope;
      it "should ensure that private names stay inside their module"
        private_names_stay_inside_their_module;
      it
        "should ensure that a definition cannot reuse the name of a bound \
         variable"
        a_definition_cannot_reuse_the_name_of_a_bound_variable;
      it "should ensure that duplicate signatures are rejected"
        duplicate_signatures_are_rejected;
      it "should ensure that fixities apply to the whole block"
        fixities_apply_to_the_whole_block;
      it "should ensure that blocks accept only what belongs in them"
        blocks_accept_only_what_belongs_in_them;
      it "should ensure that unsupported declarations are named"
        unsupported_declarations_are_named;
    ]
