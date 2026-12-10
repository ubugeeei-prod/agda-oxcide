open Test_support
open Source_cases

let strictly_positive_datatypes_are_accepted () =
  accepts
    {|
data Tree : Set where
  leaf : Tree
  node : (ℕ → Tree) → Tree
data Rose : Set where
  rose : List Rose → Rose
data W (A : Set) (B : A → Set) : Set where
  sup : (a : A) → (B a → W A B) → W A B
|}

let an_occurrence_left_of_an_arrow_is_rejected () =
  rejects "data Bad : Set where\n  bad : (Bad → ℕ) → Bad\n"
    "Bad is not strictly positive";
  rejects "data Bad : Set where\n  bad : ((Bad → ℕ) → ℕ) → Bad\n"
    "Bad is not strictly positive";
  rejects "data Bad (A : Set) : Set where\n  bad : (Bad A → A) → Bad A\n"
    "Bad is not strictly positive"

let an_occurrence_under_an_unknown_function_is_rejected () =
  (* Nothing is known about how a variable uses its argument. *)
  rejects "data Bad (F : Set → Set) : Set where\n  bad : F (Bad F) → Bad F\n"
    "Bad is not strictly positive";
  rejects
    {|
Not : Set → Set
Not A = A → ⊥
data Bad : Set where
  bad : Not Bad → Bad
|}
    "Bad is not strictly positive"

let positivity_passes_through_positive_parameters () =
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
    "Bad is not strictly positive"

let mutual_datatypes_are_checked_together () =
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
    "is not strictly positive"

let records_are_checked_like_datatypes () =
  rejects
    {|
record Bad : Set where
  inductive
  constructor bad
  field
    out : Bad → ℕ
|}
    "Bad is not strictly positive"

let () =
  describe "positivity"
    [
      it "should ensure that strictly positive datatypes are accepted"
        strictly_positive_datatypes_are_accepted;
      it "should ensure that an occurrence left of an arrow is rejected"
        an_occurrence_left_of_an_arrow_is_rejected;
      it
        "should ensure that an occurrence under an unknown function is rejected"
        an_occurrence_under_an_unknown_function_is_rejected;
      it "should ensure that positivity passes through positive parameters"
        positivity_passes_through_positive_parameters;
      it "should ensure that mutual datatypes are checked together"
        mutual_datatypes_are_checked_together;
      it "should ensure that records are checked like datatypes"
        records_are_checked_like_datatypes;
    ]
