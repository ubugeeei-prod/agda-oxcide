let describe = Test.describe

open Source_cases

let () =
  describe "patterns" @@ fun it ->
  it "should check types, coverage, and recursive calls in literal splits"
    (fun () ->
      let prefix = "open import Agda.Builtin.String using (String)\n" in
      rejects
        (prefix ^ "f : String → ℕ\nf \"\" = 0\n")
        "incomplete pattern matching";
      rejects
        (prefix ^ "f : ℕ → ℕ\nf \"\" = 0\nf _ = 1\n")
        "a literal pattern cannot match";
      rejects
        (prefix
       ^ "data Choice : Set where a b : Choice\n\
          f : Choice → ℕ\n\
          f a = 0\n\
          f \"\" = 1\n")
        "a literal pattern cannot match";
      rejects
        (prefix ^ "f : String → ℕ\nf \"\" = 0\nf s = f s\n")
        "termination checking failed");
  let vec =
    {|
data Vec (A : Set) : ℕ → Set where
  [] : Vec A zero
  _∷ᵛ_ : ∀ {n} → A → Vec A n → Vec A (suc n)
|}
  in
  it "should ensure that hidden fields get wildcards or names" (fun () ->
      accepts
        (vec
       ^ {|
head : ∀ {A n} → Vec A (suc n) → A
head (x ∷ᵛ xs) = x
length : ∀ {A n} → Vec A n → ℕ
length [] = 0
length (_∷ᵛ_ {n} x xs) = suc n
length′ : ∀ {A n} → Vec A n → ℕ
length′ [] = 0
length′ (_∷ᵛ_ {n = k} x xs) = suc k
|}
        );
      rejects
        (vec
       ^ "f : ∀ {A n} → Vec A n → ℕ\nf (_∷ᵛ_ {m = k} x xs) = k\nf [] = 0\n")
        "unexpected hidden pattern");
  it "should ensure that constructor patterns take exactly their fields"
    (fun () ->
      rejects "f : ℕ → ℕ\nf (suc n m) = n\nf zero = 0\n" "too many arguments";
      rejects "f : ℕ → ℕ\nf (suc) = 0\nf zero = 0\n" "too few arguments";
      rejects "f : ℕ → ℕ\nf (n m) = n\n" "only a constructor can be applied";
      (* A name that is not a constructor is a variable. *)
      accepts "f : ℕ → ℕ\nf anything = anything\n");
  it "should resolve qualified constructors in patterns and using bindings"
    (fun () ->
      accepts
        {|
module Hidden where
  data Triple : Set where
    _◁_▷_ : ℕ → ℕ → ℕ → Triple

  record Pair : Set where
    constructor _,_
    field first second : ℕ

first : Hidden.Triple → ℕ
first (x Hidden.◁ y ▷ z) = x

first-law : first (2 Hidden.◁ 3 ▷ 4) ≡ 2
first-law = refl

second : Hidden.Pair → ℕ
second p using x Hidden., y ← p = y

second-law : second (2 Hidden., 3) ≡ 3
second-law = refl

second-prefix : Hidden.Pair → ℕ
second-prefix p using Hidden._,_ x y ← p = y

second-prefix-law : second-prefix (2 Hidden., 3) ≡ 3
second-prefix-law = refl
|});
  it "should ensure that hidden arguments of a function can be matched"
    (fun () ->
      accepts
        {|
f : {n : ℕ} → ℕ
f {zero} = 0
f {suc n} = n
a : f {3} ≡ 2
a = refl
g : {m n : ℕ} → ℕ
g {n = k} = k
b : g {1} {2} ≡ 2
b = refl
|};
      rejects "f : ℕ → ℕ\nf {n} = n\n" "unexpected hidden argument pattern");
  it "should ensure that literals, as-patterns, and wildcards are patterns"
    (fun () ->
      accepts
        {|
f : ℕ → ℕ
f 0 = 10
f 1 = 11
f (suc (suc n)) = n
a : f 0 + f 1 + f 5 ≡ 24
a = refl
dup : List ℕ → List ℕ
dup [] = []
dup whole@(x ∷ _) = x ∷ whole
b : dup (1 ∷ 2 ∷ []) ≡ 1 ∷ 1 ∷ 2 ∷ []
b = refl
|};
      rejects "f : ℕ → ℕ → ℕ\nf n n = n\n" "repeated pattern variable");
  it "should name a hidden argument that a pattern matches" (fun () ->
      accepts
        {|
pred : {n : ℕ} → ℕ
pred n@{suc m} = n + m
pred {zero} = 0

values : pred {3} ≡ 5
values = refl
|});
  it "should refuse reflection beyond name literals until it is checked"
    (fun () ->
      rejects "x : ℕ\nx = unquote zero\n" "a tactic needs the";
      rejects "f : ℕ → ℕ\nf (quote zero) = 0\nf _ = 1\n"
        "quote needs the QNAME builtin";
      rejects "unquoteDecl f = m\n" "unsupported: reflection";
      rejects "macro\n  m : ℕ\n  m = 0\n" "a tactic needs the AGDATERM builtin";
      rejects "x : ℕ\nx = 0.5\n" "unsupported: floating-point literals");
  it "should refuse unfolding outside opaque blocks" (fun () ->
      rejects "x : ℕ\nx = 0\nunfolding x\n"
        "Unfolding declarations can only appear as the first declaration");
  it "should refuse face constraints in patterns and expressions" (fun () ->
      rejects "f : ℕ → ℕ\nf (n = 0) = 0\n"
        "unsupported: cubical face constraints";
      rejects "f : ℕ → ℕ\nf = λ { (n = 0) → 0 }\n"
        "unsupported: cubical face constraints";
      rejects "x : ℕ\nx = (0 = 0)\n" "unsupported: cubical face constraints");
  it "should ensure that clause heads must name the function" (fun () ->
      rejects "f : ℕ → ℕ\nf n = n\ng n = n\n" "missing type signature for g";
      rejects "f : ℕ → ℕ\n... | zero = 0\n" "ellipsis";
      rejects
        "x : ℕ\nx = 0\ndata D : Set where\n  c : D\nf : D → ℕ\nf M.c = 0\n"
        "must be a constructor");
  it "should reject unusable numeric and textual literal patterns" (fun () ->
      rejects "f : ℕ → ℕ\nf -1 = 0\nf _ = 1\n"
        "negative literals cannot be used in patterns";
      accepts "f : ℕ → ℕ\nf -0 = 0\nf _ = 1\na : f 0 ≡ 0\na = refl\n";
      accepts "f : ℕ → ℕ\nf 256 = 0\nf _ = 1\na : f 256 ≡ 0\na = refl\n";
      rejects "f : ℕ → ℕ\nf 257 = 0\nf _ = 1\n"
        "unsupported: this literal pattern";
      rejects ~bare:true
        "module test where\ndata T : Set where\n  t : T\nf : T → T\nf 0 = t\n"
        "unsupported: this literal pattern";
      let chars = "open import Agda.Builtin.Char\n" in
      rejects
        (chars ^ "f : Char → ℕ\nf '\\55296' = 0\nf _ = 1\n")
        "a character literal cannot be a surrogate";
      rejects
        "open import Agda.Builtin.String\n\
         f : String → ℕ\n\
         f \"\\q\" = 0\n\
         f _ = 1\n"
        "escape");
  it "should refuse a pattern name that is a constructor and a synonym"
    (fun () ->
      (* Agda 2.8.0: "Ambiguous name c". Two constructors are resolved by
         the type instead. *)
      let opened second =
        "module A where\n  data D : Set where\n    c : D\nmodule B where\n"
        ^ second ^ "open A\nopen B\nf : A.D → ℕ\nf c = 0\n"
      in
      rejects (opened "  pattern c = 0\n") "ambiguous name";
      accepts (opened "  data E : Set where\n    c : E\n"));
  it "should reject expressions that are not patterns" (fun () ->
      rejects "f : (ℕ → ℕ) → ℕ\nf (λ x → x) = 0\n" "this is not a pattern";
      rejects
        "record P : Set where\n\
        \  field\n\
        \    x : ℕ\n\
         f : P → ℕ\n\
         f record { x = a ; x = b } = a\n"
        "duplicate record field: x";
      rejects "f : ℕ → ℕ\nf record { absent = a } = a\n"
        "no record in scope has the written fields");
  it "should reject clause shapes that define nothing they can check" (fun () ->
      rejects "f : ℕ → ℕ\nf n with n\n... x | zero = 0\n... x | suc m = m\n"
        "an ellipsis cannot take further patterns";
      rejects "f : ℕ\n... | x = 0\n" "an ellipsis needs a preceding with clause";
      rejects "module M where\n  f : ℕ\n  f = 0\nM.f = 1\n"
        "expected a function clause");
  it "should refuse a named where module below a with clause" (fun () ->
      (* Pinned Agda accepts this; it is refused as unsupported. *)
      rejects
        {|
f : ℕ → ℕ
f n with n
... | k = h
  module W where
    h : ℕ
    h = 0
|}
        "unsupported: a named where module in a with")
