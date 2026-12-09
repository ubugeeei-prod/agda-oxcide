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
      case "postulates and generalizable variables are declared"
        postulates_and_generalizable_variables_are_declared;
    ]
