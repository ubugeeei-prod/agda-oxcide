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

let an_ellipsis_needs_a_parent () =
  rejects "f : ℕ → ℕ\n... | zero = 0\n" "ellipsis"

let () =
  describe "auxiliary"
    [
      it "should ensure that rewrite replaces the left side in the goal"
        rewrite_replaces_the_left_side_in_the_goal;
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
      it "should ensure that an ellipsis needs a parent"
        an_ellipsis_needs_a_parent;
    ]
