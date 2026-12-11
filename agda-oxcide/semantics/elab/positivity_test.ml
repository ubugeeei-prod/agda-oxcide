let describe = Test.describe

open Source_cases

let () =
  describe "positivity" @@ fun it ->
  it "should ensure that strictly positive datatypes are accepted" (fun () ->
      accepts
        {|
data Tree : Set where
  leaf : Tree
  node : (ℕ → Tree) → Tree
data Rose : Set where
  rose : List Rose → Rose
data W (A : Set) (B : A → Set) : Set where
  sup : (a : A) → (B a → W A B) → W A B
|});
  it "should ensure that an occurrence left of an arrow is rejected" (fun () ->
      rejects "data Bad : Set where\n  bad : (Bad → ℕ) → Bad\n"
        "Bad is not strictly positive";
      rejects "data Bad : Set where\n  bad : ((Bad → ℕ) → ℕ) → Bad\n"
        "Bad is not strictly positive";
      rejects "data Bad (A : Set) : Set where\n  bad : (Bad A → A) → Bad A\n"
        "Bad is not strictly positive");
  it "should ensure that an occurrence under an unknown function is rejected"
    (fun () ->
      (* Nothing is known about how a variable uses its argument. *)
      rejects
        "data Bad (F : Set → Set) : Set where\n  bad : F (Bad F) → Bad F\n"
        "Bad is not strictly positive";
      rejects
        {|
Not : Set → Set
Not A = A → ⊥
data Bad : Set where
  bad : Not Bad → Bad
|}
        "Bad is not strictly positive");
  it "should ensure that positivity passes through positive parameters"
    (fun () ->
      accepts
        {|
data Pair (A B : Set) : Set where
  _,_ : A → B → Pair A B
data Maybe (A : Set) : Set where
  nothing : Maybe A
  just : A → Maybe A
data Term : Set where
  var : ℕ → Term
  app : Pair Term Term → Term
  opt : Maybe (List Term) → Term
|};
      (* The parameter of Neg is used negatively, so nesting through it is bad. *)
      rejects
        {|
data Neg (A : Set) : Set where
  neg : (A → ℕ) → Neg A
data Bad : Set where
  bad : Neg Bad → Bad
|}
        "Bad is not strictly positive");
  it "should hide the positivity of an abstract datatype outside its scope"
    (fun () ->
      let box =
        "abstract\n  data Box (A : Set) : Set where\n    box : A → Box A\n"
      in
      accepts (box ^ "  data Good : Set where\n    good : Box Good → Good\n");
      rejects
        (box ^ "data Bad : Set where\n  bad : Box Bad → Bad\n")
        "Bad is not strictly positive");
  it "should ensure that mutual datatypes are checked together" (fun () ->
      accepts
        {|
data Even : Set
data Odd : Set
data Even where
  ezero : Even
  esuc : Odd → Even
data Odd where
  osuc : Even → Odd
|};
      rejects
        {|
data A : Set
data B : Set
data A where
  a : (B → ℕ) → A
data B where
  b : A → B
|}
        "is not strictly positive");
  it "should ensure that records are checked like datatypes" (fun () ->
      rejects
        {|
record Bad : Set where
  inductive
  constructor bad
  field
    out : Bad → ℕ
|}
        "Bad is not strictly positive")
