open Test_support
open Source_cases

let pair =
  {|
record _×_ (A B : Set) : Set where
  constructor _,_
  field
    fst : A
    snd : B
open _×_
|}

let sigma =
  {|
record Σ (A : Set) (B : A → Set) : Set where
  constructor _,_
  field
    π₁ : A
    π₂ : B π₁
open Σ
T : Bool → Set
T true = ℕ
T false = Bool
|}

let irrelevant =
  {|
record Irr (A : Set) : Set where
  constructor [_]
  field .irr : A
open Irr
|}

let a_function_is_defined_by_the_fields_of_its_result () =
  (* Written before the function or after it, the projection is the same. *)
  accepts
    (pair
   ^ {|
before : ℕ → ℕ × Bool
fst (before n) = suc n
snd (before n) = true
after : ℕ → ℕ × Bool
after n .fst = suc n
after n .snd = true
a : fst (before 2) ≡ 3
a = refl
b : after 2 .snd ≡ true
b = refl
c : ∀ n → before n ≡ (suc n , true)
c n = refl
d : ∀ n → before n ≡ after n
d n = refl
constant : ℕ × Bool
fst constant = 0
snd constant = false
e : constant ≡ (0 , false)
e = refl
|}
    )

let fields_match_recurse_and_use_with () =
  accepts
    (pair
   ^ {|
count : ℕ → ℕ × Bool
fst (count zero) = 0
fst (count (suc n)) = fst (count n)
snd (count zero) = true
snd (count (suc n)) = false
a : count 3 ≡ (0 , false)
a = refl
choose : ℕ → ℕ × Bool
fst (choose n) with n
... | zero = 1
... | suc m = m
snd (choose n) = true
b : fst (choose 0) ≡ 1
b = refl
c : fst (choose 5) ≡ 4
c = refl
|}
    );
  (* The clauses of the fields may alternate. *)
  accepts
    (pair
   ^ {|
flip : Bool → ℕ × Bool
fst (flip true) = 1
snd (flip true) = false
fst (flip false) = 0
snd (flip false) = true
a : flip false ≡ (0 , true)
a = refl
|}
    )

let projections_nest_and_take_further_arguments () =
  accepts
    (pair
   ^ {|
nest : ℕ → (ℕ × Bool) × ℕ
fst (fst (nest n)) = n
snd (fst (nest n)) = false
snd (nest n) = n + n
a : nest 2 ≡ ((2 , false) , 4)
a = refl
later : ℕ → (ℕ × Bool) × ℕ
later n .fst .fst = n
later n .fst .snd = false
later n .snd = n + n
b : ∀ n → nest n ≡ later n
b n = refl
function : ℕ → (ℕ → ℕ) × Bool
fst (function n) m = n + m
snd (function n) = true
c : fst (function 2) 3 ≡ 5
c = refl
|}
    )

let hidden_arguments_stay_in_place () =
  accepts
    (pair
   ^ {|
r : {A : Set} → ℕ → {B : Set} → ℕ × Bool
fst (r n) = n
snd (r {A} n {B}) = true
a : fst (r {ℕ} 4 {Bool}) ≡ 4
a = refl
|}
    );
  rejects
    (pair ^ "r : ℕ → ℕ → ℕ × Bool\nfst (r n) = n\nsnd (r n m) = true\n")
    "the projection fst applies to r after its 2 explicit arguments, but 1 are \
     matched here"

let a_later_field_sees_the_fields_given_before_it () =
  accepts (sigma ^ "dep : Bool → Σ Bool T\nπ₁ (dep b) = true\nπ₂ (dep b) = 5\n");
  (* A field is known to the clauses that follow all of its own. *)
  rejects
    (sigma ^ "dep : Bool → Σ Bool T\nπ₂ (dep b) = 5\nπ₁ (dep b) = true\n")
    "unsolved constraint";
  rejects
    (sigma
   ^ {|
dep : Bool → Σ Bool T
π₁ (dep true) = true
π₂ (dep false) = 5
π₁ (dep false) = true
π₂ (dep true) = 5
|}
    )
    "unsolved constraint"

let every_field_must_be_defined_and_belong_to_the_result () =
  rejects
    (pair ^ "p : ℕ → ℕ × Bool\nfst (p n) = suc n\n")
    "incomplete pattern matching: no clause defines the field snd of p";
  rejects
    (pair ^ "p : ℕ → ℕ\nfst (p n) = suc n\n")
    "p cannot be defined by projections: its result type Nat is not a record \
     type";
  rejects
    (pair ^ sigma ^ "p : ℕ → ℕ × Bool\nπ₁ (p n) = true\nsnd (p n) = true\n")
    "π₁ is not a field of the record type Nat × Bool";
  rejects (pair ^ "fst (p n) = 1\n") "missing type signature for p"

let recursion_through_a_field_must_decrease () =
  rejects
    (pair ^ "p : ℕ → ℕ × Bool\nfst (p n) = fst (p n)\nsnd (p n) = true\n")
    "termination checking failed";
  rejects
    (pair ^ "p : ℕ → ℕ × Bool\nfst (p n) = 0\nsnd (p n) = snd (p (suc n))\n")
    "termination checking failed"

let an_irrelevant_field_may_take_irrelevant_arguments_apart () =
  accepts
    (irrelevant
   ^ {|
keep : {A : Set} → .(Irr A) → Irr A
irr (keep [ a ]) = a
pick : .Bool → Irr ℕ
irr (pick true) = 1
irr (pick false) = 0
local : .ℕ → Irr ℕ
irr (local n) = helper n
  where
  helper : ℕ → ℕ
  helper m = m
|}
    );
  (* Outside an irrelevant field the argument stays out of reach. *)
  rejects
    (irrelevant ^ "bad : {A : Set} → .(Irr A) → Irr A\nbad [ a ] = [ a ]\n")
    "cannot match on an irrelevant argument"

let forms_that_are_not_implemented_are_named () =
  rejects
    (pair
   ^ {|
mixed : ℕ → ℕ × Bool
mixed zero = 0 , true
fst (mixed (suc n)) = n
snd (mixed (suc n)) = false
|}
    )
    "unsupported: clauses of mixed both with and without a projection";
  rejects
    {|
record Wrap : Set where
  no-eta-equality
  constructor wrap
  field unwrap : ℕ
open Wrap
w : ℕ → Wrap
unwrap (w n) = n
|}
    "unsupported: a definition by projections of a record without eta-equality"

let () =
  describe "copatterns"
    [
      it "should ensure that a function is defined by the fields of its result"
        a_function_is_defined_by_the_fields_of_its_result;
      it "should ensure that fields match, recurse, and use with"
        fields_match_recurse_and_use_with;
      it "should ensure that projections nest and take further arguments"
        projections_nest_and_take_further_arguments;
      it "should ensure that hidden arguments stay in place"
        hidden_arguments_stay_in_place;
      it "should ensure that a later field sees the fields given before it"
        a_later_field_sees_the_fields_given_before_it;
      it
        "should ensure that every field must be defined and belong to the \
         result"
        every_field_must_be_defined_and_belong_to_the_result;
      it "should ensure that recursion through a field must decrease"
        recursion_through_a_field_must_decrease;
      it
        "should ensure that an irrelevant field may take irrelevant arguments \
         apart"
        an_irrelevant_field_may_take_irrelevant_arguments_apart;
      it "should ensure that forms that are not implemented are named"
        forms_that_are_not_implemented_are_named;
    ]
