let describe = Test.describe

open Source_cases

let () =
  describe "abstraction" @@ fun it ->
  let not = "not : Bool → Bool\nnot true = false\nnot false = true\n" in
  it "should infer a local with-function result from its branches" (fun () ->
      let select branches =
        {|open import Agda.Builtin.Nat using (_==_)

select : ℕ → ℕ
select n = helper n
  where
  helper : ℕ → _
  helper m with m == 0
|}
        ^ branches
      in
      accepts
        (select
           {|
  ... | true = 0
  ... | false = m

selected : select 3 ≡ 3
selected = refl
|});
      rejects (select {|
  ... | true = 0
  ... | false = true
|}) "!=<";
      rejects
        (select {|
  ... | true = _
  ... | false = _
|})
        "unsolved metavariable");
  it "should reject abstraction over a parameter of the enclosing clause"
    (fun () ->
      rejects
        {|
select : ℕ → ℕ
select n = helper n
  where
  helper : ℕ → _
  helper m with n
  ... | zero = m
  ... | suc predecessor = predecessor
|}
        "cannot with on a variable bound outside this definition");
  it "should ensure that the goal is generalized over the value" (fun () ->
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
        "!=<");
  it "should ensure that later arguments are generalized too" (fun () ->
      accepts
        (not
       ^ {|
lemma : (f : ℕ → Bool) (n : ℕ) → f n ≡ true → not (f n) ≡ false
lemma f n p with f n
lemma f n p | true = refl
lemma f n () | false
|}
        ));
  it "should ensure that the equation can be kept" (fun () ->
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
        "!=<");
  it "should ensure that several values and nested abstractions work" (fun () ->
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
|});
  it "should ensure that a with-function computes like its clauses" (fun () ->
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
|});
  it "should abstract a goal that mentions universes of a level variable"
    (fun () ->
      (* Pinned Agda 2.8.0 accepts this module. *)
      accepts ~options:"{-# OPTIONS --prop #-}\n"
        {|
open import Agda.Primitive
universe : (ℓ : Level) (n : ℕ) → Set (lsuc ℓ)
universe ℓ n with n
... | zero = Prop ℓ
... | suc _ = Set ℓ
computes : (ℓ : Level) → universe ℓ zero ≡ Prop ℓ
computes ℓ = refl
proof : (ℓ : Level) (n : ℕ) (P : Prop ℓ) → Set ℓ → ℕ
proof ℓ n P A with n
... | zero = 0
... | suc m = m
|});
  it "should ensure that an abstraction that breaks a type is rejected"
    (fun () ->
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
        "the type of the generated with-function is not well-formed");
  it "should reject a rewrite that would erase a used binder" (fun () ->
      rejects
        {|
bad : (g : (ℕ → ℕ) → ℕ) (f : ℕ → ℕ → ℕ) (n k : ℕ) →
      g (λ x → f x x) ≡ k → suc (g (f n)) ≡ suc k
bad g f n k p rewrite p = refl
|}
        "!=<");
  it "should ensure that keeping an equation needs the EQUALITY builtin"
    (fun () ->
      rejects ~bare:true
        {|
data N : Set where
  z : N
f : N → N
f n with n in eq
... | m = m
|}
        "this needs the EQUALITY builtin")
