let describe = Test.describe

open Source_cases

let () =
  describe "auxiliary" @@ fun it ->
  let lemmas =
    {|
+-zero : ∀ n → n + 0 ≡ n
+-zero zero = refl
+-zero (suc n) rewrite +-zero n = refl
+-suc : ∀ m n → m + suc n ≡ suc (m + n)
+-suc zero n = refl
+-suc (suc m) n rewrite +-suc m n = refl
|}
  in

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
  in
  it "should ensure that rewrite replaces the left side in the goal" (fun () ->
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
        "!=<");
  it "should check simultaneous inline with patterns for coverage" (fun () ->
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
        "incomplete pattern matching");
  it "should check inline with scrutinees before binding any patterns"
    (fun () ->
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
        "an inline with does not take separate clauses");
  it "should read an ellipsis after an absurd inline with as its sibling"
    (fun () ->
      accepts
        {|
pick : (n : ℕ) → (ℕ → ⊥) → Bool → ℕ
pick n no b with b
... | true with () ← no n
... | false = 2

picked : (no : ℕ → ⊥) → pick 0 no false ≡ 2
picked no = refl
|};
      rejects
        {|
pick : (n : ℕ) → (ℕ → ⊥) → Bool → ℕ
pick n no b with b
... | true with () ← no n
... | false | x = 2
|}
        "this with-clause has more patterns than its parent");
  it "should scope completed inline groups over following with expressions"
    (fun () ->
      accepts
        {|
chain : ℕ → ℕ
chain n with first ← suc n
        with second ← suc first
        with third ← suc (first + second)
        = third

chain-result : chain 1 ≡ 6
chain-result = refl

ordinary : ℕ → Bool → ℕ
ordinary n flag with x ← suc n | flag
                with x
... | true | y = x + y
... | false | y = n

ordinary-result : ordinary 1 true ≡ 4
ordinary-result = refl
|};
      rejects "bad : ℕ → ℕ\nbad n with n\n      with m ← n\n... | k = k\n"
        "an inline with item cannot follow an ordinary one");
  it "should ensure that a rewrite takes no pattern in the clauses below"
    (fun () ->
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
        "this with-clause has more patterns than its parent");
  it "should ensure that rewrite needs an equation" (fun () ->
      rejects "f : ∀ n → n + 0 ≡ n\nf n rewrite n = refl\n"
        "rewrite needs a proof of an equation";
      rejects "f : ∀ n → n + 0 ≡ n\nf n rewrite suc = refl\n"
        "rewrite needs a proof of an equation");
  it "should ensure that with-clauses follow their parent" (fun () ->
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
      accepts
        {|
f : ℕ → Bool → ℕ
f n b with b
f n b | true = n
f n b | false = 0
|};
      rejects "f : ℕ → ℕ\nf n with n\n" "incomplete pattern matching";
      rejects "f : ℕ → ℕ\nf n with n\n... | zero = 0\n"
        "incomplete pattern matching");
  it "should ensure that with-patterns match the abstracted values in number"
    (fun () ->
      rejects
        {|
f : ℕ → ℕ
f n with n
... | zero | zero = 0
... | suc _ | _ = 1
|}
        "this with-clause has more patterns than its parent";
      rejects
        {|
f : ℕ → ℕ → ℕ
f m n with m | n
... | zero = 0
... | suc _ = 1
|}
        "this with-clause has fewer patterns than its parent");
  it "should ensure that a with-clause may refine the parent's patterns"
    a_with_clause_may_refine_the_parent's_patterns;
  it "should resolve an ellipsis binder in lexical scope" (fun () ->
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
|});
  it "should bind inline patterns before checking ordinary with branches"
    (fun () ->
      accepts
        {|
open import Agda.Builtin.Sigma

pair : ℕ → Σ ℕ (λ _ → ℕ)
pair n = n , suc n

choose : ℕ → Bool → ℕ
choose n b with (x , y) ← pair n | b
... | true with n
...   | zero = x
...   | suc _ = y
choose n b | false = y

chosen : choose 3 true ≡ 4
chosen = refl

otherwise : choose 3 false ≡ 4
otherwise = refl
|};
      accepts
        {|
from-inline : ℕ → Bool → ℕ
from-inline n b with k ← suc n | suc k | b
... | zero  | true  = 0
... | zero  | false = 0
... | suc j | true  = j
... | suc j | false = n

computed : from-inline 4 true ≡ 5
computed = refl
|});
  it "should keep the constraint on repeated names written in one clause"
    (fun () ->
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
        "repeated pattern variable: n");
  it "should apply the precedence of patterns and equations" (fun () ->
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
|});
  it "should ensure that an ellipsis needs a parent" (fun () ->
      rejects "f : ℕ → ℕ\n... | zero = 0\n" "ellipsis");
  it "should check termination through a separately checked clause" (fun () ->
      rejects
        {|
loop : ℕ → ℕ → ℕ
loop (suc o) (suc p) = 0
loop o zero with true
... | b rewrite refl {x = o} = loop o zero
loop zero (suc p) = 0
|}
        "termination checking failed for loop");
  it "should reject a separately checked clause that no branch selects"
    (fun () ->
      rejects
        {|
choose : ℕ → ℕ → ℕ
choose (suc o) (suc p) = 0
choose _ _ = 0
choose o zero with true
... | b rewrite refl {x = o} = 1
|}
        "this clause is unreachable and was not checked")
