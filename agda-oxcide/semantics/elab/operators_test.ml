open Test_support
open Source_cases

let fixities_decide_how_operators_group () =
  accepts
    {|
infixl 6 _⊕_
infixl 7 _⊗_
_⊕_ : ℕ → ℕ → ℕ
m ⊕ n = m + n
_⊗_ : ℕ → ℕ → ℕ
m ⊗ n = m * n
a : 1 ⊕ 2 ⊗ 3 ≡ 7
a = refl
b : 2 ⊗ 3 ⊕ 1 ≡ 7
b = refl
|};
  (* A fixity declared after its operator, in the same block, applies. *)
  accepts
    {|
_⊕_ : ℕ → ℕ → ℕ
m ⊕ n = m + n
infixr 5 _⊕_
c : (1 ⊕ 2 ⊕ 3) ≡ 6
c = refl
|}

let mixfix_prefix_and_closed_operators_resolve () =
  accepts
    {|
if_then_else_ : {A : Set} → Bool → A → A → A
if true then x else y = x
if false then x else y = y
not_ : Bool → Bool
not true = false
not false = true
⟦_⟧ : Bool → ℕ
⟦ b ⟧ = if b then 1 else 0
a : ⟦ not false ⟧ + ⟦ true ⟧ ≡ 2
a = refl
|}

let a_variable_can_be_an_operator () =
  accepts
    {|
fold : (_∙_ : ℕ → ℕ → ℕ) → ℕ → List ℕ → ℕ
fold _∙_ e [] = e
fold _∙_ e (x ∷ xs) = x ∙ fold _∙_ e xs
six : fold _+_ 0 (1 ∷ 2 ∷ 3 ∷ []) ≡ 6
six = refl
|}

let applications_that_do_not_parse_are_errors () =
  rejects "x : ℕ\nx = 1 +\n" "could not parse this operator application";
  rejects "x : ℕ\nx = + 1\n" "could not parse this operator application";
  (* Non-associative operators do not chain. *)
  rejects "x : Set\nx = 1 ≡ 1 ≡ 1\n" "could not parse this operator application";
  rejects "f : ℕ → ℕ\nf x + y = x\n" "missing type signature"

let map =
  "map : {A B : Set} → (A → B) → List A → List B\n\
   map f [] = []\n\
   map f (x ∷ xs) = f x ∷ map f xs\n"

let sections_are_functions_of_the_open_operand () =
  accepts
    (map
   ^ {|
a : map (_+ 1) (1 ∷ 2 ∷ []) ≡ 2 ∷ 3 ∷ []
a = refl
b : map (10 *_) (1 ∷ 2 ∷ []) ≡ 10 ∷ 20 ∷ []
b = refl
c : map (_∷ []) (1 ∷ 2 ∷ []) ≡ (1 ∷ []) ∷ (2 ∷ []) ∷ []
c = refl
d : map (0 ∷_) ((1 ∷ []) ∷ []) ≡ (0 ∷ 1 ∷ []) ∷ []
d = refl
e : ℕ → ℕ
e = _+ 1
f : (2 +_) ≡ (λ n → suc (suc n))
f = refl
|}
    );
  (* The operand that is there keeps its side. *)
  accepts
    {|
infixl 6 _∸_
_∸_ : ℕ → ℕ → ℕ
m ∸ zero = m
zero ∸ suc n = zero
suc m ∸ suc n = m ∸ n
a : (_∸ 1) 5 ≡ 4
a = refl
b : (5 ∸_) 1 ≡ 4
b = refl
|};
  rejects "a : ℕ\na = (_+ 1) 2 3\n" "is not a function type";
  rejects "a : ℕ\na = _⊕ 1\n" "not in scope: _⊕"

let sections_follow_the_precedence_of_their_operator () =
  let compose =
    "infixr 9 _∘_\n_∘_ : (ℕ → ℕ) → (ℕ → ℕ) → ℕ → ℕ\n(f ∘ g) x = f (g x)\n"
  in
  (* With the first hole open the rest is the right operand, which for a
     right-associative operator takes operators of the same level. *)
  accepts
    (compose
   ^ {|
a : (ℕ → ℕ) → ℕ → ℕ
a = _∘ suc ∘ suc
b : a suc 0 ≡ 3
b = refl
c : (_+ 1 * 2) 3 ≡ 5
c = refl
d : (1 + 2 +_) 3 ≡ 6
d = refl
e : (2 * 3 +_) 1 ≡ 7
e = refl
|}
    );
  rejects "a : ℕ → ℕ\na = _+ 1 + 2\n"
    "could not parse this operator application";
  rejects "a : ℕ → ℕ\na = 1 +_ * 2\n"
    "could not parse this operator application";
  rejects
    (compose ^ "a : (ℕ → ℕ) → ℕ → ℕ\na = suc ∘_ ∘ suc\n")
    "could not parse this operator application";
  rejects
    (compose ^ "a : (ℕ → ℕ) → ℕ → ℕ\na = suc ∘ suc ∘_\n")
    "could not parse this operator application"

let operators_of_several_parts_have_sections_too () =
  accepts
    {|
if_then_else_ : {A : Set} → ℕ → A → A → A
if zero then x else y = y
if suc n then x else y = x
infix 5 _⟨_⟩_
_⟨_⟩_ : ℕ → (ℕ → ℕ → ℕ) → ℕ → ℕ
x ⟨ f ⟩ y = f x y
a : (if 1 then 2 else_) 3 ≡ 2
a = refl
b : (_⟨ _+_ ⟩ 2) 3 ≡ 5
b = refl
c : (3 ⟨ _+_ ⟩_) 2 ≡ 5
c = refl
|}

let a_hole_between_two_parts_may_be_left_open () =
  let pairs =
    {|
record _×_ (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B
⟨_,_⟩ : ℕ → ℕ → ℕ × ℕ
⟨ a , b ⟩ = a , b
|}
  in
  accepts
    (pairs
   ^ {|
a : ⟨ 1 ,_⟩ 2 ≡ (1 , 2)
a = refl
b : ⟨_, 2 ⟩ 1 ≡ (1 , 2)
b = refl
if_then_else_ : Bool → ℕ → ℕ → ℕ
if true then a else b = a
if false then a else b = b
c : (if_then 1 else 2) true ≡ 1
c = refl
d : (if true then_else 2) 5 ≡ 5
d = refl
apply : (ℕ → ℕ × ℕ) → ℕ → ℕ × ℕ
apply f n = f n
e : apply ⟨ 3 ,_⟩ 4 ≡ (3 , 4)
e = refl
f : ℕ → ℕ × ℕ
f = ⟨ 7 ,_⟩
|}
    );
  (* It is a function of the operand that is not there. *)
  rejects
    (pairs ^ "bad : ℕ × ℕ\nbad = ⟨ 1 ,_⟩\n")
    "Nat → Nat × Nat !=< Nat × Nat";
  (* A variable of that name is the variable. *)
  accepts (pairs ^ "g : ℕ → ℕ × ℕ\ng ,_⟩ = ⟨ 1 , ,_⟩ ⟩\n")

let a_name_that_is_also_an_operator_part_is_read_by_its_place () =
  (* The operator has a part of its own: the prelude's [_+_] is in scope,
     and a second definition of that name would be refused. *)
  let parity =
    {|
data Sign : Set where
  - ⊹ : Sign
data Parity : Set where
  0ℙ 1ℙ : Parity
infixl 7 _⊹_
_⊹_ : Parity → Parity → Parity
0ℙ ⊹ p = p
1ℙ ⊹ 0ℙ = 1ℙ
1ℙ ⊹ 1ℙ = 0ℙ
f : Sign → Parity
f ⊹ = 0ℙ
f - = 1ℙ
|}
  in
  (* A clause head defines the operator whose signature is waiting; in a
     pattern and alone the name is the constructor. *)
  accepts
    (parity
   ^ {|
a : f ⊹ ≡ 0ℙ
a = refl
b : Sign
b = ⊹
c : Parity → Parity → Parity
c = _⊹_
d : _⊹_ 1ℙ 1ℙ ≡ 0ℙ
d = refl
|}
    );
  (* In an expression that can be read both ways neither reading is taken. *)
  rejects (parity ^ "a : 1ℙ ⊹ 1ℙ ≡ 0ℙ\na = refl\n") "ambiguous";
  rejects (parity ^ "c : Parity\nc = f ⊹ ⊹ f -\n") "ambiguous";
  rejects
    (parity ^ "g : Sign → Sign → Sign\ng s t = s\nd : Sign\nd = g ⊹ -\n")
    "ambiguous"

let a_name_with_an_underscore_is_still_a_name () =
  (* In a pattern it is a variable, and in scope it is that variable. *)
  accepts "a : ℕ → ℕ\na _+ = _+\nb : (_+ 1) 2 ≡ 3\nb = refl\n";
  accepts "f : (ℕ → ℕ) → ℕ\nf _+ = _+ 1\nb : f suc ≡ 2\nb = refl\n";
  rejects "f : List ℕ → ℕ\nf (_∷ xs) = 0\nf [] = 1\n"
    "only a constructor can be applied"

let prefix_and_postfix_operators_keep_to_their_form () =
  let operators =
    "infix 6 ⊖_\n\
     ⊖_ : ℕ → ℕ\n\
     ⊖ n = n\n\
     infix 6 _‼\n\
     _‼ : ℕ → ℕ\n\
     n ‼ = n\n\
     infixl 6 _⊕_\n\
     _⊕_ : ℕ → ℕ → ℕ\n\
     m ⊕ n = m + n\n\
     infixr 6 _⊗_\n\
     _⊗_ : ℕ → ℕ → ℕ\n\
     m ⊗ n = m + n\n"
  in
  let parses expression =
    accepts (operators ^ "a : ℕ\na = " ^ expression ^ "\n")
  in
  let fails expression =
    rejects
      (operators ^ "a : ℕ\na = " ^ expression ^ "\n")
      "could not parse this operator application"
  in
  List.iter parses
    [
      "⊖ ⊖ 1";
      "1 ‼ ‼";
      "⊖ 1 ⊗ 2";
      "1 ⊗ ⊖ 2";
      "1 ‼ ⊕ 2";
      "1 ⊕ 2 ‼";
      "⊖ 1 * 2";
      "1 * 2 ‼";
    ];
  List.iter fails
    [
      "⊖ 1 ⊕ 2"; "1 ⊕ ⊖ 2"; "1 ‼ ⊗ 2"; "1 ⊗ 2 ‼"; "⊖ 1 ‼"; "1 * ⊖ 2"; "1 ‼ * 2";
    ]

let a_shared_constructor_name_has_one_fixity () =
  let own declaration =
    declaration ^ "data V : Set where\n  [] : V\n  _∷_ : ℕ → V → V\n"
  in
  (* A declaration without a fixity takes the one the name already has, in
     expressions and in patterns. *)
  accepts
    (own ""
   ^ {|
l : List ℕ
l = 1 ∷ 2 ∷ []
v : V
v = 1 ∷ 2 ∷ []
f : V → ℕ
f [] = 0
f (x ∷ y ∷ zs) = x
f (x ∷ []) = x
|}
    );
  accepts
    (own "infixr 5 _∷_\n"
   ^ "v : V\nv = 1 ∷ 2 ∷ []\nl : List ℕ\nl = 1 ∷ 2 ∷ []\n");
  (* One level with two associativities is not associative. *)
  accepts (own "infix 5 _∷_\n" ^ "l : List ℕ\nl = 1 ∷ []\n");
  rejects
    (own "infix 5 _∷_\n" ^ "l : List ℕ\nl = 1 ∷ 2 ∷ []\n")
    "could not parse this operator application";
  rejects
    "infixl 5 _∷_\n\
     data V : Set where\n\
    \  [] : V\n\
    \  _∷_ : V → ℕ → V\n\
     v : V\n\
     v = [] ∷ 1 ∷ 2\n"
    "could not parse this operator application";
  (* Two levels are ambiguous even for a single use. *)
  rejects
    (own "infixr 4 _∷_\n" ^ "v : V\nv = 1 ∷ []\n")
    "different precedence levels";
  (* The name itself is still usable. *)
  accepts (own "infixr 4 _∷_\n" ^ "v : V\nv = _∷_ 1 []\n")

let subscripts_spell_universe_levels () =
  accepts {|
a : Set₁
a = Set
b : Set₂
b = Set₁
c : Set₁₁
c = Set₁₀
|};
  rejects "a : Set₁\na = Set₁\n" "Set₂ !=< Set₁";
  rejects "a : Setₓ\na = Set\n" "not in scope: Setₓ";
  (* A local name shadows the sort. *)
  accepts "shadow : (Set : Set₁) → Set₁\nshadow Set = Set\n"

let literals_must_fit_a_machine_integer () =
  accepts "x : ℕ\nx = 4611686018427387903\n";
  rejects "x : ℕ\nx = 99999999999999999999999999\n"
    "outside the supported range"

(* Positions inside a long chain come from the operand that went wrong,
   however deeply the chain nests. *)
let errors_in_operator_chains_point_at_their_operand () =
  let chain =
    String.concat " + " (List.init 300 (fun index -> string_of_int index))
  in
  let at text =
    match check text with
    | Ok _ -> failf "accepted:\n%s" text
    | Error (diagnostic : Check.diagnostic) ->
        (diagnostic.line, diagnostic.column)
  in
  let line, column = at ("a : ℕ\na = " ^ chain ^ " + true + 1\n") in
  equal_int ~expected:8 line;
  equal_int ~expected:(5 + String.length chain + 3) column;
  let line, column = at ("b : ℕ\nb = true + " ^ chain ^ "\n") in
  equal_int ~expected:8 line;
  equal_int ~expected:5 column

let () =
  describe "operators"
    [
      it "should ensure that errors in operator chains point at their operand"
        errors_in_operator_chains_point_at_their_operand;
      it "should ensure that fixities decide how operators group"
        fixities_decide_how_operators_group;
      it "should ensure that mixfix, prefix, and closed operators resolve"
        mixfix_prefix_and_closed_operators_resolve;
      it "should ensure that a variable can be an operator"
        a_variable_can_be_an_operator;
      it "should ensure that applications that do not parse are errors"
        applications_that_do_not_parse_are_errors;
      it "should ensure that sections are functions of the open operand"
        sections_are_functions_of_the_open_operand;
      it "should ensure that sections follow the precedence of their operator"
        sections_follow_the_precedence_of_their_operator;
      it "should ensure that operators of several parts have sections too"
        operators_of_several_parts_have_sections_too;
      it "should ensure that a hole between two parts may be left open"
        a_hole_between_two_parts_may_be_left_open;
      it
        "should ensure that a name that is also an operator part is read by \
         its place"
        a_name_that_is_also_an_operator_part_is_read_by_its_place;
      it "should ensure that a name with an underscore is still a name"
        a_name_with_an_underscore_is_still_a_name;
      it "should ensure that prefix and postfix operators keep to their form"
        prefix_and_postfix_operators_keep_to_their_form;
      it "should ensure that a shared constructor name has one fixity"
        a_shared_constructor_name_has_one_fixity;
      it "should ensure that subscripts spell universe levels"
        subscripts_spell_universe_levels;
      it "should ensure that literals must fit a machine integer"
        literals_must_fit_a_machine_integer;
    ]
