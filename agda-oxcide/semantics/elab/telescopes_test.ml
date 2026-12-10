open Test_support
open Source_cases

let levels =
  {|
open import Agda.Primitive using (Level; lzero; lsuc; _⊔_)
variable
  a b : Level
  A B : Set a
  x y : A
|}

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

let a_telescope_gives_each_variable_its_own_levels () =
  (* The parameters of a module are generalized before they are elaborated,
     so the variables their types mention are shared, except levels. *)
  accepts
    (levels
   ^ {|
module M (f : A → B) where
  apply : A → B
  apply z = f z
t : (Set → ℕ) → Set → ℕ
t = M.apply
u : (Set → ℕ) → Set → ℕ
u = M.apply {lsuc lzero} {Set} {lzero} {ℕ}
|}
    )

let a_parameter_without_a_type_may_get_it_from_the_body () =
  accepts
    {|
module _ {A : Set} {e} (f : A → A) where
  g : e ≡ f e → A
  g _ = e
t : ℕ
t = g {e = 3} (λ x → x) refl
|};
  (* What neither the telescope nor the body says is still unknown when the
     module ends. *)
  rejects "module _ {A : Set} {e} (f : A → A) where\n  g : A → A\n  g x = f x\n"
    "unsolved metavariable"

let telescope_dependencies_keep_their_lexical_parameters () =
  accepts
    {|
module Owner (X : Set) where
  variable
    Family : X → Set
    selected : (x : X) → Family x

  module Shadow (X : Set) where
    module Evidence (p : selected ≡ selected) where
      result : selected ≡ selected
      result = p

proof :
  Owner.Shadow.Evidence.result ℕ Bool {λ _ → ℕ} {λ _ → 0} refl ≡ refl
proof = refl
|};
  accepts
    {|
open import Agda.Primitive using (Level; lzero)
variable
  a : Level
  Carrier : Set a

module Shared (A : Set a) (x : Carrier) where
  value : Carrier
  value = x

shared : Shared.value {lzero} {ℕ} ℕ 0 ≡ 0
shared = refl
|}

let () =
  describe "telescopes"
    [
      it "should retain lexical parameters and share earlier telescope levels"
        telescope_dependencies_keep_their_lexical_parameters;
      it "should ensure that module parameters are generalized"
        module_parameters_are_generalized;
      it
        "should ensure that a parameter without a type may get it from the body"
        a_parameter_without_a_type_may_get_it_from_the_body;
      it "should ensure that a telescope gives each variable its own levels"
        a_telescope_gives_each_variable_its_own_levels;
    ]
