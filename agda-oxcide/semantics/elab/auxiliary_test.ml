open Test_support
open Source_cases

let lemmas =
  {|
+-zero : ∀ n → n + 0 ≡ n
+-zero zero = refl
+-zero (suc n) rewrite +-zero n = refl
+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n rewrite +-suc m n = refl
|}

let rewrite_replaces_the_left_side_in_the_goal () =
  accepts
    (lemmas
   ^ {|
+-comm : ∀ m n → m + n ≡ n + m
+-comm zero n rewrite +-zero n = refl
+-comm (suc m) n rewrite +-suc n m | +-comm m n = refl
|}
    );
  rejects
    {|
+-zero : ∀ n → n + 0 ≡ n
+-zero zero = refl
+-zero (suc n) = refl
|}
    "!=<"

let a_rewrite_takes_no_pattern_in_the_clauses_below () =
  let even =
    "even : ℕ → Bool\n\
     even zero = true\n\
     even (suc zero) = false\n\
     even (suc (suc n)) = even n\n"
  in
  (* The clauses below a rewrite and a with write a pattern for the with
     only. *)
  accepts
    (lemmas ^ even
   ^ {|
f : ∀ n → even (n + 0) ≡ even n
f n rewrite +-zero n with even n
... | true = refl
... | false = refl
g : ∀ m n → even (m + 0) ≡ even m → even (n + 0) ≡ even n
g m n p rewrite +-zero m | +-zero n with even m | even n
... | true | true = refl
... | true | false = refl
... | false | true = refl
... | false | false = refl
h : ∀ n → Bool → even (n + 0) ≡ even n
h n b with b
... | true rewrite +-zero n = refl
... | false rewrite +-zero n = refl
|}
    );
  rejects
    (lemmas ^ even
   ^ {|
f : ∀ n → even (n + 0) ≡ even n
f n rewrite +-zero n with even n
... | _ | true = refl
... | _ | false = refl
|}
    )
    "this with-clause has more patterns than its parent"

let inline_with_checks_patterns_as_one_group () =
  accepts
    {|
choose : (flag : Bool) → flag ≡ true → ℕ
choose flag proof with true ← flag | refl ← proof = 1

result : choose true refl ≡ 1
result = refl

data Box : Set where
  box : ℕ → Box

unbox : Box → ℕ
unbox value with box n <- value = n

contents : unbox (box 2) ≡ 2
contents = refl

successor : ℕ → ℕ
successor n with n ← suc n = n

shadowed : successor 2 ≡ 3
shadowed = refl
|};
  rejects {|
incomplete : Bool → ℕ
incomplete flag with true ← flag = 1
|}
    "incomplete pattern matching"

let inline_with_scrutinees_are_checked_before_binding_patterns () =
  rejects {|
bad : ℕ → ℕ
bad n with captured ← n | _ ← captured = n
|}
    "not in scope: captured";
  rejects {|
bad : ℕ → ℕ
bad n with captured ← n
... | m = m
|}
    "an inline with does not take separate clauses"

let rewrite_needs_an_equation () =
  rejects "f : ∀ n → n + 0 ≡ n\nf n rewrite n = refl\n"
    "rewrite needs a proof of an equation";
  rejects "f : ∀ n → n + 0 ≡ n\nf n rewrite suc = refl\n"
    "rewrite needs a proof of an equation"

let with_clauses_follow_their_parent () =
  accepts
    {|
classify : ℕ → ℕ
classify n with n
... | zero = 0
... | suc zero = 1
... | suc (suc _) = 2
a : classify 5 ≡ 2
a = refl
|};
  (* The parent's patterns can be repeated instead of an ellipsis. *)
  accepts {|
f : ℕ → Bool → ℕ
f n b with b
f n b | true = n
f n b | false = 0
|};
  rejects "f : ℕ → ℕ\nf n with n\n" "incomplete pattern matching";
  rejects "f : ℕ → ℕ\nf n with n\n... | zero = 0\n"
    "incomplete pattern matching"

let with_patterns_match_the_abstracted_values_in_number () =
  rejects {|
f : ℕ → ℕ
f n with n
... | zero | zero = 0
... | suc _ | _ = 1
|}
    "this with-clause has more patterns than its parent";
  rejects {|
f : ℕ → ℕ → ℕ
f m n with m | n
... | zero = 0
... | suc _ = 1
|}
    "this with-clause has fewer patterns than its parent"

let a_with_clause_may_refine_the_parent's_patterns () =
  accepts
    {|
pred? : (n : ℕ) → Bool → ℕ
pred? n b with b
pred? zero b | true = 0
pred? (suc n) b | true = n
pred? n b | false = n
a : pred? 5 true ≡ 4
a = refl
|}

let an_ellipsis_binds_the_newest_pattern_name () =
  accepts
    {|
choose : ℕ → Bool → ℕ
choose n b with b | suc n
... | true | n = n
... | false | _ = n

new : choose 3 true ≡ 4
new = refl

old : choose 3 false ≡ 3
old = refl

nested : ℕ → ℕ
nested n with suc n
... | n with suc n
...   | w = n + w

newest : nested 3 ≡ 9
newest = refl
|}

let explicit_with_prefixes_keep_their_same_clause_constraint () =
  accepts
    {|
f : ℕ → ℕ
f n with suc n
f old | n = old + n

test : f 3 ≡ 7
test = refl
|};
  rejects "f : ℕ → ℕ\nf n with suc n\nf n | n = n\n"
    "repeated pattern variable: n";
  rejects "f : ℕ → ℕ\nf n with n | suc n\n... | k | k = k\n"
    "repeated pattern variable: k";
  rejects "f : ℕ → ℕ → ℕ\nf n n with suc n\n... | n = n\n"
    "repeated pattern variable: n"

let with_equation_names_follow_pattern_scope () =
  accepts
    {|
from : {m n : ℕ} → m ≡ n → ℕ
from {m} _ = m

parent : ℕ → ℕ
parent n with suc n in n
... | x = n

child : ℕ → ℕ
child n with suc n in n
... | n = n

last : ℕ → ℕ
last n with suc n in eq | suc (suc n) in eq
... | x | y = from eq

parent-value : parent 3 ≡ 3
parent-value = refl

child-value : child 3 ≡ 4
child-value = refl

last-value : last 3 ≡ 5
last-value = refl
|}

let an_ellipsis_needs_a_parent () =
  rejects "f : ℕ → ℕ\n... | zero = 0\n" "ellipsis"

let () =
  describe "auxiliary"
    [
      it "should ensure that rewrite replaces the left side in the goal"
        rewrite_replaces_the_left_side_in_the_goal;
      it "should check simultaneous inline with patterns for coverage"
        inline_with_checks_patterns_as_one_group;
      it "should check inline with scrutinees before binding any patterns"
        inline_with_scrutinees_are_checked_before_binding_patterns;
      it "should ensure that a rewrite takes no pattern in the clauses below"
        a_rewrite_takes_no_pattern_in_the_clauses_below;
      it "should ensure that rewrite needs an equation"
        rewrite_needs_an_equation;
      it "should ensure that with-clauses follow their parent"
        with_clauses_follow_their_parent;
      it
        "should ensure that with-patterns match the abstracted values in number"
        with_patterns_match_the_abstracted_values_in_number;
      it "should ensure that a with-clause may refine the parent's patterns"
        a_with_clause_may_refine_the_parent's_patterns;
      it "should resolve an ellipsis binder in lexical scope"
        an_ellipsis_binds_the_newest_pattern_name;
      it "should keep the constraint on repeated names written in one clause"
        explicit_with_prefixes_keep_their_same_clause_constraint;
      it "should apply the precedence of patterns and equations"
        with_equation_names_follow_pattern_scope;
      it "should ensure that an ellipsis needs a parent"
        an_ellipsis_needs_a_parent;
    ]
