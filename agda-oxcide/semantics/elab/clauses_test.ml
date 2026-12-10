open Test_support
open Source_cases

let every_case_needs_a_clause () =
  accepts
    "f : Bool → Bool → ℕ\nf true true = 0\nf true false = 1\nf false _ = 2\n";
  rejects "f : Bool → Bool\nf true = false\n" "incomplete pattern matching";
  rejects "f : ℕ → ℕ → ℕ\nf zero zero = 0\nf (suc n) m = 1\n"
    "incomplete pattern matching";
  rejects "f : Bool → ℕ\n" "missing definition"

let a_case_with_an_empty_argument_needs_no_clause () =
  accepts
    {|
data Fin : ℕ → Set where
  fzero : ∀ {n} → Fin (suc n)
  fsuc : ∀ {n} → Fin n → Fin (suc n)
data Vec (A : Set) : ℕ → Set where
  [] : Vec A zero
  _∷ᵛ_ : ∀ {n} → A → Vec A n → Vec A (suc n)
lookup : ∀ {A n} → Vec A n → Fin n → A
lookup (x ∷ᵛ xs) fzero = x
lookup (x ∷ᵛ xs) (fsuc i) = lookup xs i
explode : {A : Set} → ⊥ → A
explode ()
no-fin : Fin zero → ℕ
no-fin ()
|};
  rejects "f : ℕ → ⊥\nf ()\n" "not absurd"

let a_record_with_an_empty_field_is_empty () =
  let records =
    {|
data Empty : Set where
record Irr (A : Set) : Set where
  constructor [_]
  field .irr : A
record _×_ (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B
|}
  in
  accepts
    (records
   ^ {|
a : {W : Set} → Irr Empty → W
a ()
b : {W : Set} → .(Irr Empty) → W
b ()
c : {W : Set} → ℕ × (ℕ × Irr Empty) → W
c ()
d : {W : Set} → ℕ × (1 ≡ 2) → W
d ()
e : {W : Set} → (n : ℕ) → (n ≡ 1) × (n ≡ 2) → W
e n (refl , ())
-- A case with such an argument needs no clause.
f : Bool → Irr Empty → ℕ
f true x = 1
|}
    );
  rejects (records ^ "a : {W : Set} → ℕ × ℕ → W\na ()\n") "not absurd";
  (* A datatype is empty only when no constructor applies, whatever the
     constructors take. *)
  rejects
    (records
   ^ "data Box : Set where\n\
     \  box : Empty → Box\n\
      a : {W : Set} → Box → W\n\
      a ()\n")
    "this pattern is not absurd: the constructor box applies";
  (* A record without eta-equality is not looked into. *)
  rejects
    (records
   ^ {|
record R : Set where
  no-eta-equality
  constructor mk
  field x : Empty
a : {W : Set} → R → W
a ()
|}
    )
    "this pattern is not absurd: the constructor mk applies";
  rejects
    (records
   ^ {|
record R : Set where
  inductive
  constructor mk
  field
    x : Empty
    next : R
a : {W : Set} → R → W
a ()
|}
    )
    "this pattern is not absurd: the constructor mk applies"

let clauses_that_cannot_be_reached_are_rejected () =
  rejects "f : ℕ → ℕ\nf n = n\nf zero = 1\n" "unreachable";
  rejects "f : Bool → ℕ\nf true = 0\nf false = 1\nf _ = 2\n" "unreachable";
  rejects "f : Bool → ℕ\nf false = 0\nf true\n" "no right-hand side"

let later_clauses_fill_the_remaining_cases () =
  accepts
    {|
_==_ : ℕ → ℕ → Bool
zero == zero = true
suc m == suc n = m == n
_ == _ = false
a : (3 == 3) ≡ true
a = refl
b : (3 == 4) ≡ false
b = refl
c : (0 == 4) ≡ false
c = refl
|}

let definitions_compute_by_their_clauses () =
  accepts
    {|
_++_ : {A : Set} → List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)
a : (1 ∷ 2 ∷ []) ++ (3 ∷ []) ≡ 1 ∷ 2 ∷ 3 ∷ []
a = refl
left-identity : (xs : List ℕ) → [] ++ xs ≡ xs
left-identity xs = refl
|};
  (* The second argument is not inspected, so this is not by computation. *)
  rejects
    {|
_++_ : {A : Set} → List A → List A → List A
[] ++ ys = ys
(x ∷ xs) ++ ys = x ∷ (xs ++ ys)
right-identity : (xs : List ℕ) → xs ++ [] ≡ xs
right-identity xs = refl
|}
    "!=<"

let an_undecided_split_waits_for_another () =
  (* Matching the equation first is undecided until the Boolean is known. *)
  accepts
    {|
pick : Bool → ℕ
pick true = 1
pick false = 2
f : (b : Bool) → pick b ≡ 1 → Bool
f true refl = true
f false ()
|}

let arities_and_argument_counts_are_checked () =
  rejects "f : ℕ → ℕ\nf n m = n\n" "too many arguments";
  (* Clauses may take different numbers of arguments. *)
  accepts
    {|
f : ℕ → ℕ → ℕ
f zero = λ m → m
f (suc n) m = n
a : f 0 5 ≡ 5
a = refl
b : f 3 5 ≡ 2
b = refl
|}

let () =
  describe "clauses"
    [
      it "should ensure that every case needs a clause"
        every_case_needs_a_clause;
      it "should ensure that a case with an empty argument needs no clause"
        a_case_with_an_empty_argument_needs_no_clause;
      it "should ensure that a record with an empty field is empty"
        a_record_with_an_empty_field_is_empty;
      it "should ensure that clauses that cannot be reached are rejected"
        clauses_that_cannot_be_reached_are_rejected;
      it "should ensure that later clauses fill the remaining cases"
        later_clauses_fill_the_remaining_cases;
      it "should ensure that definitions compute by their clauses"
        definitions_compute_by_their_clauses;
      it "should ensure that an undecided split waits for another"
        an_undecided_split_waits_for_another;
      it "should ensure that arities and argument counts are checked"
        arities_and_argument_counts_are_checked;
    ]
