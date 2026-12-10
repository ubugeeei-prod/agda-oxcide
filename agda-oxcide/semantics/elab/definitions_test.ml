open Test_support
open Source_cases

let a_signature_needs_a_definition_and_the_reverse () =
  rejects "f : ℕ → ℕ\n" "missing definition of f";
  rejects "f : ℕ\ng : ℕ\ng = 0\n" "missing definition of f";
  rejects "f zero = 0\n" "missing type signature for f";
  rejects "f : ℕ → ℕ\nf n = n\ng n = n\n" "missing type signature for g"

let a_definition_without_a_signature_takes_the_inferred_type () =
  accepts {|
two = suc (suc zero)
a : two ≡ 2
a = refl
ℕ′ = ℕ
b : ℕ′
b = two
|};
  rejects "two = suc (suc zero)\nb : Bool\nb = two\n" "!=<"

let clauses_of_a_function_are_contiguous () =
  rejects {|
f : ℕ → ℕ
f zero = 0
g : ℕ
g = 1
f (suc n) = n
|}
    "incomplete pattern matching"

let anonymous_definitions_are_checked_and_not_named () =
  equal_int ~expected:1 (definitions "_ : 1 + 1 ≡ 2\n_ = refl\n" - 1);
  accepts "_ : ℕ\n_ = 0\n_ : Bool\n_ = true\n";
  rejects "_ : 1 + 1 ≡ 3\n_ = refl\n" "!=<";
  rejects "_ : ℕ\n" "missing definition"

let where_blocks_see_the_clause's_variables () =
  accepts
    {|
f : ℕ → ℕ → ℕ
f m n = helper + helper
  where
  helper : ℕ
  helper = m * n
a : f 2 3 ≡ 12
a = refl
g : ℕ → ℕ
g zero = base
  where
  base = 7
g (suc n) = n
b : g 0 ≡ 7
b = refl
|};
  (* A where block belongs to one clause only. *)
  rejects {|
g : ℕ → ℕ
g zero = base
  where
  base = 7
g (suc n) = base
|}
    "not in scope: base"

let a_recursive_call_under_applied_lemmas_is_checked () =
  (* While a function is being defined its own calls are stuck. A lemma
     applied to such a call is stuck on it too, and stays so until the
     definition is complete. *)
  accepts
    {|
sym : ∀ {A : Set} {x y : A} → x ≡ y → y ≡ x
sym refl = refl
cong : ∀ {A B : Set} (f : A → B) {x y : A} → x ≡ y → f x ≡ f y
cong f refl = refl
trans : ∀ {A : Set} {x y z : A} → x ≡ y → y ≡ z → x ≡ z
trans refl q = q
+-identityʳ : ∀ n → n + 0 ≡ n
+-identityʳ zero = refl
+-identityʳ (suc n) = sym (cong suc (sym (+-identityʳ n)))
+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n = trans refl (trans (cong suc (+-suc m n)) refl)
|}

let postulates_and_generalizable_variables_are_declared () =
  accepts {|
postulate
  A : Set
  a : A
  f : A → A
x : A
x = f (f a)
|};
  accepts
    {|
variable
  B : Set
  n : ℕ
id : B → B
id x = x
one : id 1 ≡ 1
one = refl
|}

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

let () =
  run "definitions"
    [
      case "a signature needs a definition and the reverse"
        a_signature_needs_a_definition_and_the_reverse;
      case "a definition without a signature takes the inferred type"
        a_definition_without_a_signature_takes_the_inferred_type;
      case "clauses of a function are contiguous"
        clauses_of_a_function_are_contiguous;
      case "anonymous definitions are checked and not named"
        anonymous_definitions_are_checked_and_not_named;
      case "where blocks see the clause's variables"
        where_blocks_see_the_clause's_variables;
      case "a recursive call under applied lemmas is checked"
        a_recursive_call_under_applied_lemmas_is_checked;
      case "postulates and generalizable variables are declared"
        postulates_and_generalizable_variables_are_declared;
      case "a level left open by a variable's type is generalized too"
        a_level_left_open_by_a_variable's_type_is_generalized_too;
    ]
