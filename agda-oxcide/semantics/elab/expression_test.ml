open Test_support
open Source_cases

let hidden_arguments_are_inserted_and_can_be_given () =
  accepts
    {|
id : {A : Set} → A → A
id x = x
a : ℕ
a = id 1
b : ℕ
b = id {ℕ} 1
c : ℕ
c = id {A = ℕ} 1
const : {A : Set} {B : Set} → A → B → A
const x _ = x
d : ℕ
d = const {B = Bool} 1 true
|};
  rejects {|
id : {A : Set} → A → A
id x = x
bad : ℕ
bad = id {Bool} 1
|} "!=<";
  rejects {|
f : ℕ → ℕ
f x = x
bad : ℕ
bad = f {ℕ} 1
|}
    "unexpected hidden argument"

let hidden_lambdas_are_inserted_for_hidden_function_types () =
  accepts
    {|
id : {A : Set} → A → A
id = λ x → x
id′ : {A : Set} → A → A
id′ = λ {A} x → x
id″ : {A : Set} → A → A
id″ {A} = λ (x : A) → x
use : ({A : Set} → A → A) → ℕ
use f = f 1
a : use id ≡ 1
a = refl
|};
  rejects "f : ℕ → ℕ\nf = λ {x} → x\n" "hidden"

let functions_are_applied_to_as_many_arguments_as_they_take () =
  rejects "f : ℕ → ℕ\nf x = x\nbad : ℕ\nbad = f 1 2\n" "is not a function type";
  rejects "bad : ℕ\nbad = 1 2\n" "is not a function type";
  accepts
    {|
apply : {A B : Set} → (A → B) → A → B
apply f x = f x
a : apply suc 1 ≡ 2
a = refl
b : apply (apply (λ f → f) suc) 1 ≡ 2
b = refl
|}

let lambdas_need_a_function_type () =
  rejects "bad : ℕ\nbad = λ x → x\n" "a lambda cannot have the type";
  accepts "f : ℕ → ℕ → ℕ\nf = λ x y → x + y\n";
  accepts "f : (A : Set) → A → A\nf = λ A (x : A) → x\n";
  rejects "f : (A : Set) → A → A\nf = λ A (x : ℕ) → x\n" "!=<";
  (* Without an expected type the binder's type is found from its use. *)
  accepts "a : (λ x → x + 1) 1 ≡ 2\na = refl\n"

let let_and_underscore_are_checked () =
  accepts
    {|
a : ℕ
a = let x = 1 ; y = x + x in y * y
b : a ≡ 4
b = refl
c : ℕ
c = let f : ℕ → ℕ
        f n = suc n
    in f (f 0)
d : c ≡ 2
d = refl
pair : {A : Set} → A → A → List A
pair x y = x ∷ y ∷ []
e : List ℕ
e = pair {_} 1 2
|};
  rejects "a : ℕ\na = let x = true in x\n" "!=<"

let record_expressions_need_a_record_type () =
  let r = "record R : Set where\n  field\n    n : ℕ\n    b : Bool\n" in
  accepts (r ^ "x : R\nx = record { n = 1 ; b = true }\n");
  accepts (r ^ "x : R\nx = record { b = true ; n = 1 }\n");
  rejects (r ^ "x : R\nx = record { n = 1 }\n") "missing record field: b";
  rejects (r ^ "x : R\nx = record { n = 1 ; b = true ; c = 0 }\n") "not a field";
  rejects (r ^ "x : R\nx = record { n = true ; b = true }\n") "!=<";
  rejects "x : ℕ\nx = record { n = 1 }\n" "is not a record type"

let instance_arguments_are_declared_and_passed_but_not_searched () =
  accepts
    {|
it : {A : Set} → {{A}} → A
it {{x}} = x
a : it {{3}} ≡ 3
a = refl
named : {A : Set} {{x : A}} → A
named {{x = y}} = y
b : named {{x = 4}} ≡ 4
b = refl
|};
  (* Finding an instance is not implemented, so leaving one out is an error
     even where a search would succeed. *)
  rejects "it : {A : Set} → {{A}} → A\nit {{x}} = x\nn : ℕ\nn = it\n"
    "unsupported: instance argument resolution";
  rejects "it : {A : Set} → {{A}} → A\nit {{x}} = x\nn : ℕ\nn = it {{true}}\n"
    "!=<"

let () =
  run "expression"
    [
      case "hidden arguments are inserted and can be given"
        hidden_arguments_are_inserted_and_can_be_given;
      case "hidden lambdas are inserted for hidden function types"
        hidden_lambdas_are_inserted_for_hidden_function_types;
      case "functions are applied to as many arguments as they take"
        functions_are_applied_to_as_many_arguments_as_they_take;
      case "lambdas need a function type" lambdas_need_a_function_type;
      case "let and underscore are checked" let_and_underscore_are_checked;
      case "instance arguments are declared and passed but not searched"
        instance_arguments_are_declared_and_passed_but_not_searched;
      case "record expressions need a record type"
        record_expressions_need_a_record_type;
    ]
