open Test_support
open Source_cases

let the_innermost_binding_of_a_name_wins () =
  accepts
    {|
x : ℕ
x = 1
inner : ℕ → ℕ
inner x = x
a : inner 5 ≡ 5
a = refl
shadowed : (λ (x : Bool) → x) true ≡ true
shadowed = refl
nested : (λ (y : ℕ) → λ (y : Bool) → y) 0 false ≡ false
nested = refl
|};
  (* A let-bound definition shadows a variable … *)
  accepts "f : ℕ → ℕ\nf n = let n = 7 in n\na : f 0 ≡ 7\na = refl\n";
  (* … and so does a variable of a local function. *)
  accepts
    {|
f : ℕ → ℕ
f n = g 1
  where
  g : ℕ → ℕ
  g n = n
a : f 0 ≡ 1
a = refl
|}

let constructors_are_resolved_by_the_expected_type () =
  let overloaded =
    {|
data Colour : Set where
  red green : Colour
data Light : Set where
  red amber : Light
|}
  in
  accepts (overloaded ^ "c : Colour\nc = red\nl : Light\nl = red\n");
  accepts (overloaded ^ "c : List Colour\nc = red ∷ green ∷ []\n");
  rejects (overloaded ^ "bad = red\n") "ambiguous constructor";
  rejects (overloaded ^ "c : Colour\nc = amber\n") "!=<";
  rejects (overloaded ^ "c : ℕ\nc = red\n") "no constructor of this name builds"

let constructor_parameters_come_from_the_type_not_the_term () =
  accepts
    {|
data Maybe (A : Set) : Set where
  nothing : Maybe A
  just : A → Maybe A
a : Maybe ℕ
a = just 1
b : Maybe (Maybe Bool)
b = just nothing
c : just 1 ≡ just (0 + 1)
c = refl
wrap : ℕ → Maybe ℕ
wrap = just
|}

let sorts_are_names_until_they_are_shadowed () =
  accepts "a : Set₁\na = Set\n";
  accepts
    {|
open import Agda.Primitive using (Level; lzero; lsuc; Setω)
u : (ℓ : Level) → Set (lsuc ℓ)
u ℓ = Set ℓ
v : u lzero
v = ℕ
every : Setω
every = (ℓ : Level) → Set ℓ
|};
  (* Setω is a name of Agda.Primitive, and Prop needs an unsupported option. *)
  rejects "every : Setω\nevery = (A : Set) → A\n" "not in scope: Setω";
  rejects "a : Set₁\na = Prop\n" "not in scope: Prop";
  rejects "a : Set₂\na = Prop₁\n" "not in scope: Prop₁";
  rejects "a : Set\na = Set ℕ ℕ\n" "at most one explicit level"

let definitions_in_a_module_take_its_parameters () =
  accepts
    {|
module M (A : Set) (a : A) where
  it : A
  it = a
  twice : (A → A) → A
  twice f = f (f it)
inside : M.it ℕ 3 ≡ 3
inside = refl
applied : M.twice ℕ 3 suc ≡ 5
applied = refl
|}

let misused_names_are_reported () =
  rejects {|
variable
  A : Set
f : ℕ
f = A
|} "generalizable variable";
  rejects "f : .ℕ → ℕ\nf n = n\n" "n is irrelevant"

let () =
  run "heads"
    [
      case "the innermost binding of a name wins"
        the_innermost_binding_of_a_name_wins;
      case "constructors are resolved by the expected type"
        constructors_are_resolved_by_the_expected_type;
      case "constructor parameters come from the type, not the term"
        constructor_parameters_come_from_the_type_not_the_term;
      case "sorts are names until they are shadowed"
        sorts_are_names_until_they_are_shadowed;
      case "definitions in a module take its parameters"
        definitions_in_a_module_take_its_parameters;
      case "misused names are reported" misused_names_are_reported;
    ]
