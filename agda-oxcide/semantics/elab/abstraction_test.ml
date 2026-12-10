open Test_support
open Source_cases

let not = "not : Bool → Bool\nnot true = false\nnot false = true\n"

let the_goal_is_generalized_over_the_value () =
  accepts
    (not
   ^ {|
involutive : (f : ℕ → Bool) (n : ℕ) → not (not (f n)) ≡ f n
involutive f n with f n
... | true = refl
... | false = refl
|}
    );
  (* Without the abstraction the goal does not compute. *)
  rejects
    (not
   ^ {|
involutive : (f : ℕ → Bool) (n : ℕ) → not (not (f n)) ≡ f n
involutive f n = refl
|}
    )
    "!=<"

let later_arguments_are_generalized_too () =
  accepts
    (not
   ^ {|
lemma : (f : ℕ → Bool) (n : ℕ) → f n ≡ true → not (f n) ≡ false
lemma f n p with f n
lemma f n p | true = refl
lemma f n () | false
|}
    )

let the_equation_can_be_kept () =
  let use = "use : (b : Bool) → b ≡ true → ℕ\nuse b p = 1\n" in
  accepts
    (use
   ^ {|
decide : (f : ℕ → Bool) (n : ℕ) → ℕ
decide f n with f n in eq
... | true = use (f n) eq
... | false = 0
|}
    );
  (* The equation relates the value to the pattern it was matched with. *)
  rejects
    (use
   ^ {|
decide : (f : ℕ → Bool) (n : ℕ) → ℕ
decide f n with f n in eq
... | true = 0
... | false = use (f n) eq
|}
    )
    "!=<"

let several_values_and_nested_abstractions_work () =
  accepts
    {|
count : (f : ℕ → Bool) (m n : ℕ) → ℕ
count f m n with f m | f n
... | true | true = 2
... | true | false = 1
... | false | true = 1
... | false | false = 0
depth : ℕ → ℕ → ℕ
depth m n with m
... | zero = 0
... | suc k with n
...   | zero = 1
...   | suc _ = 2
a : depth 3 0 ≡ 1
a = refl
b : depth 3 9 ≡ 2
b = refl
|}

let a_with_function_computes_like_its_clauses () =
  accepts
    {|
_≤?_ : ℕ → ℕ → Bool
zero ≤? _ = true
suc m ≤? zero = false
suc m ≤? suc n = m ≤? n
max : ℕ → ℕ → ℕ
max m n with m ≤? n
... | true = n
... | false = m
a : max 3 7 ≡ 7
a = refl
b : max 7 3 ≡ 7
b = refl
|}

let an_abstraction_that_breaks_a_type_is_rejected () =
  rejects
    {|
postulate
  A : Set
  f : A → A
  P : (x : A) → f x ≡ x → Set
bad : (x : A) (p : f x ≡ x) → P x p → A
bad x p q with f x
... | y = y
|}
    "the type of the generated with-function is not well-formed"

let keeping_an_equation_needs_the_equality_builtin () =
  rejects ~bare:true
    {|
data N : Set where
  z : N
f : N → N
f n with n in eq
... | m = m
|}
    "this needs the EQUALITY builtin"

let () =
  describe "abstraction"
    [
      it "should ensure that the goal is generalized over the value"
        the_goal_is_generalized_over_the_value;
      it "should ensure that later arguments are generalized too"
        later_arguments_are_generalized_too;
      it "should ensure that the equation can be kept" the_equation_can_be_kept;
      it "should ensure that several values and nested abstractions work"
        several_values_and_nested_abstractions_work;
      it "should ensure that a with-function computes like its clauses"
        a_with_function_computes_like_its_clauses;
      it "should ensure that an abstraction that breaks a type is rejected"
        an_abstraction_that_breaks_a_type_is_rejected;
      it "should ensure that keeping an equation needs the EQUALITY builtin"
        keeping_an_equation_needs_the_equality_builtin;
    ]
