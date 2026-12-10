open Test_support
open Source_cases

let decisions =
  {|
data Reflects (A : Set) : Bool → Set where
  ofʸ : A → Reflects A true
  ofⁿ : (A → ⊥) → Reflects A false
infix 2 _because_
record Dec (A : Set) : Set where
  constructor _because_
  field
    does : Bool
    proof : Reflects A does
open Dec
pattern yes a = true because ofʸ a
pattern no ¬a = false because ofⁿ ¬a
|}

let orders =
  {|
data _≤_ : ℕ → ℕ → Set where
  z≤n : ∀ {n} → zero ≤ n
  s≤s : ∀ {m n} (m≤n : m ≤ n) → suc m ≤ suc n
_<_ : ℕ → ℕ → Set
m < n = suc m ≤ n
pattern z<s {n} = s≤s (z≤n {n})
pattern s<s {m} {n} m<n = s≤s {m} {n} m<n
pattern sz<ss {n} = s<s (z<s {n})
|}

let a_synonym_is_a_pattern_and_a_value () =
  accepts
    (decisions
   ^ {|
isYes : {A : Set} → Dec A → Bool
isYes (yes _) = true
isYes (no _) = false
dec0 : (n : ℕ) → Dec (n ≡ 0)
dec0 zero = yes refl
dec0 (suc n) = no λ ()
a : isYes (dec0 0) ≡ true
a = refl
b : does (dec0 3) ≡ false
b = refl
c : ∀ {A : Set} (x : A) → yes x ≡ (true because ofʸ x)
c x = refl
|}
    );
  (* Without parameters it is a name for a pattern; with holes in its name
     it is used like an operator. *)
  accepts
    {|
pattern two = suc (suc zero)
a : two + two ≡ 4
a = refl
f : ℕ → Bool
f two = true
f _ = false
b : f 2 ≡ true
b = refl
pattern [_] x = suc x
g : ℕ → ℕ
g [ x ] = x
g zero = 0
c : [ 3 ] ≡ 4
c = refl
d : g [ 5 ] ≡ 5
d = refl
|}

let hidden_parameters_may_be_left_out () =
  accepts
    (orders
   ^ {|
a : 0 < 1
a = z<s
b : 1 < 2
b = s<s z<s
c : 1 < 2
c = sz<ss
d : 0 < 1
d = z<s {0}
pred : ∀ {m n} → suc m < suc n → m < n
pred (s<s m<n) = m<n
named : ∀ {m n} → suc m < suc n → m < n
named (s<s {m} {n} p) = p
one : ∀ {n} → 0 < suc n → ℕ
one (z<s {n}) = n
e : one (z<s {7}) ≡ 7
e = refl
|}
    );
  rejects
    (orders ^ "k : ∀ {n} → 0 < suc n\nk = z<s {m = 3}\n")
    "the pattern synonym z<s is given too many arguments"

let a_synonym_without_all_its_arguments_is_a_function () =
  accepts
    (decisions
   ^ {|
mk : {A : Set} → A → Dec A
mk = yes
a : mk 3 ≡ yes 3
a = refl
|});
  (* Its type comes from where it is used. *)
  rejects (decisions ^ "bad : {A : Set} → A → Dec A\nbad = no\n") "A !=< A → ⊥";
  rejects (decisions ^ "x = yes\n")
    "the pattern synonym yes needs all of its arguments where its type is not \
     known";
  rejects
    (decisions ^ "f : {A : Set} → Dec A → Bool\nf yes = true\nf _ = false\n")
    "the pattern synonym yes needs 1 more argument"

let the_right_side_is_built_from_constructors_and_parameters () =
  rejects "pattern oops x = suc y\n"
    "y is neither a constructor nor a parameter of the pattern synonym oops";
  rejects "pattern oops x = zero\n"
    "the parameter x of the pattern synonym oops is not used";
  rejects "pattern twice x = x + x\n" "is not a constructor in this pattern";
  rejects "pattern both x = suc x\npattern both x = suc x\n"
    "duplicate definition of both";
  (* A synonym is one from its declaration on; before it the name is a
     variable, which matches everything. *)
  rejects "f : ℕ → ℕ\nf two = 1\nf _ = 0\npattern two = suc (suc zero)\n"
    "unreachable"

let a_synonym_means_what_it_meant_where_it_was_declared () =
  let lib =
    ( "Lib",
      {|module Lib where
open import Agda.Builtin.Nat using (zero; suc) renaming (Nat to ℕ)
data Tree : Set where
  leaf : Tree
  node : Tree → ℕ → Tree → Tree
pattern single n = node leaf n leaf
|}
    )
  in
  (* The constructors need not be in scope where the synonym is used, and a
     name that means something else there does not change it. *)
  accepts ~modules:[ lib ]
    {|
open import Lib using (Tree; single)
leaf : ℕ
leaf = 0
value : Tree → ℕ
value (single n) = n
value _ = leaf
a : value (single 4) ≡ 4
a = refl
|};
  accepts ~modules:[ lib ]
    "import Lib\n\
     t : Lib.Tree\n\
     t = Lib.single 1\n\
     v : Lib.Tree → ℕ\n\
     v (Lib.single n) = n\n\
     v _ = 0\n"

let () =
  run "synonyms"
    [
      case "a synonym is a pattern and a value"
        a_synonym_is_a_pattern_and_a_value;
      case "hidden parameters may be left out" hidden_parameters_may_be_left_out;
      case "a synonym without all its arguments is a function"
        a_synonym_without_all_its_arguments_is_a_function;
      case "the right side is built from constructors and parameters"
        the_right_side_is_built_from_constructors_and_parameters;
      case "a synonym means what it meant where it was declared"
        a_synonym_means_what_it_meant_where_it_was_declared;
    ]
